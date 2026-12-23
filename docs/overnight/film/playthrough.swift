// Local playback check for the two finished encodes. Inspect samples offscreen
// at normal speed without sending the soundtrack to the user's speakers.
import Foundation
import AVFoundation
import QuartzCore

@MainActor final class Monitor {
    let player: AVPlayer
    let item: AVPlayerItem
    let output: AVPlayerItemVideoOutput
    let name: String
    var frames = Set<Int>()
    var last = -1
    var gap = 0
    var finish: Double?

    init(path: String) {
        let url = URL(fileURLWithPath:path)
        name = url.lastPathComponent
        item = AVPlayerItem(url:url)
        output = AVPlayerItemVideoOutput(pixelBufferAttributes:[
            kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
        item.add(output)
        player = AVPlayer(playerItem:item)
        player.isMuted = true
        player.actionAtItemEnd = .pause
    }
    func poll(_ time: Double) {
        guard finish == nil else { return }
        if let error = item.error ?? player.error {
            print("FAIL",name,error)
            exit(1)
        }
        let requested = output.itemTime(forHostTime:time)
        var stamp = CMTime.invalid
        if requested.isNumeric, output.hasNewPixelBuffer(forItemTime:requested),
           let image = output.copyPixelBuffer(forItemTime:requested,itemTimeForDisplay:&stamp),
           stamp.isNumeric {
            precondition(CVPixelBufferGetWidth(image)==1920 && CVPixelBufferGetHeight(image)==1080)
            let frame = Int((stamp.seconds * 30).rounded())
            gap = max(gap,frame-last-1)
            last = frame
            frames.insert(frame)
        }
        if item.currentTime().seconds >= 119.99 && player.rate == 0 { finish=time }
    }
}

@main struct Run {
    @MainActor static func main() async throws {
        let movies = CommandLine.arguments.dropFirst().map { Monitor(path:$0) }
        precondition(!movies.isEmpty)
        let start=CACurrentMediaTime()
        for movie in movies { movie.player.play() }
        while movies.contains(where: { $0.finish == nil }) {
            let t=CACurrentMediaTime()
            if t-start>142 {print("FAIL playback timeout");exit(1)}
            for movie in movies { movie.poll(t) }
            try await Task.sleep(nanoseconds:6_000_000)
        }
        for movie in movies {
            let elapsed=movie.finish!-start
            print(movie.name,"wall seconds",elapsed,"frames observed",movie.frames.count,"largest sampling gap",movie.gap)
            guard elapsed>=119.8 && elapsed<124 && movie.frames.count>3500 && movie.gap<6 else {exit(1)}
        }
        print("PASS normal speed playback")
    }
}
