// Check the actual compressed movie with Apple's media framework on this Mac.
import Foundation
import AVFoundation

@main struct Playback {
    static func main() async throws {
        let file = URL(fileURLWithPath: CommandLine.arguments[1])
        guard FileManager.default.fileExists(atPath:file.path) else {
            print("Missing movie",file.path)
            exit(2)
        }
        let asset = AVURLAsset(url: file)
        let (playable, duration) = try await asset.load(.isPlayable, .duration)
        precondition(playable && abs(duration.seconds - 120.0) < 0.01)
        let video = try await asset.loadTracks(withMediaType:.video).first!
        let audio = try await asset.loadTracks(withMediaType:.audio).first!
        let (size, rate) = try await video.load(.naturalSize, .nominalFrameRate)
        precondition(size.width == 1920 && size.height == 1080 && rate == 30)
        let reader = try AVAssetReader(asset:asset)
        let picture = AVAssetReaderTrackOutput(track:video, outputSettings:[
            kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
        let soundtrack = AVAssetReaderTrackOutput(track:audio,outputSettings:[
            AVFormatIDKey:kAudioFormatLinearPCM])
        reader.add(picture)
        reader.add(soundtrack)
        guard reader.startReading() else {
            print("Unable to read movie",String(describing:reader.error))
            exit(1)
        }
        var frame=0
        while let sample = picture.copyNextSampleBuffer() {
            precondition(sample.imageBuffer != nil)
            precondition(abs(sample.presentationTimeStamp.seconds - Double(frame)/30.0)<0.0001)
            frame+=1
        }
        var samples=0
        while let sample = soundtrack.copyNextSampleBuffer() { samples+=sample.numSamples }
        if let error = reader.error { throw error }
        precondition(reader.status == .completed && frame == 3600 && abs(samples - 5760000) <= 2048)
        print("PASS AVFoundation", file.lastPathComponent, duration.seconds, size, rate, frame, samples)
    }
}
