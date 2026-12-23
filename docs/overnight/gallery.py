"""Copy matched Gas City viewport shots to a local comparison with editable Blender models."""
from pathlib import Path
import argparse, html, json, shutil, subprocess
from urllib.parse import quote

here = Path(__file__).resolve().parent
root = here.parents[1]
work = root/'.build-tools/overnight'
dest = root/'dist/Gas City - Street Details'
views = dest/'Views'
sources = dest/'Source'
views.mkdir(parents=True,exist_ok=True)
sources.mkdir(parents=True,exist_ok=True)

args = argparse.ArgumentParser()
args.add_argument('--wheels', required=True)
args.add_argument('--fleet')
args.add_argument('--avenue')
args.add_argument('--headlights')
args.add_argument('--fleet-rain')
args.add_argument('--heritage')
args.add_argument('--architecture')
args.add_argument('--pavilion')
args.add_argument('--windows')
args.add_argument('--offices')
args.add_argument('--decks')
args.add_argument('--skyline')
args.add_argument('--equipment')
args.add_argument('--palms')
args.add_argument('--signals')
args.add_argument('--streetlights')
args.add_argument('--trees')
args.add_argument('--flowers')
args.add_argument('--airship')
args.add_argument('--advertising')
args.add_argument('--furniture')
args.add_argument('--impacts')
args.add_argument('--elevations')
args.add_argument('--service')
args.add_argument('--diners')
args.add_argument('--gates')
args.add_argument('--rail')
args.add_argument('--stations')
args.add_argument('--billboards')
args.add_argument('--loading')
args.add_argument('--independent')
args.add_argument('--entrances')
args.add_argument('--homes')
args.add_argument('--pines')
args.add_argument('--interiors')
args.add_argument('--suburbs')
args.add_argument('--eaves')
args.add_argument('--dormers')
args.add_argument('--trains')
args.add_argument('--bridges')
args.add_argument('--moorings')
args.add_argument('--shops')
args.add_argument('--paving')
config = args.parse_args()
names = ['City Sedan','Breeze GT','Vortex V12','Rust Bucket','The Last Legs','Whiff GT',
         'Wind Breaker','Cirrus XL','Lil Rip','Haul Ass','Grocery Getaway']
groups = []
blends = []
used = set()
pending = []
# Keep bookmarked addresses stable when different cameras share a filename.
aliases = {
    'serviceBase': {'airgold':'fangold', 'airnight':'fannight', 'airrain':'fanrain'},
    'goodsBBase': {'freightcase':'stencilledcase','stack':'packinglid'},
    'stationsBBase': {'canopy':'platformcanopy'},
}

def source(file, label):
    original = work/file
    shutil.copyfile(original,sources/original.name)
    blends.append(f'<a href="Source/{quote(original.name)}">{html.escape(label)}</a>')

def add(label, base, current, items):
    group = []
    for capture,title in items:
        shot = aliases.get(base,{}).get(capture,capture)
        if base=='fleetRainBase':shot='storm'+shot
        assert shot not in used, shot
        used.add(shot)
        for edition,tag,version in [('baseline',base,'old'),('current',current,'new')]:
            if version=='old' and base=='deckBase' and shot.endswith(('reserve','reserveview','extractor','skylight')):
                tag='plantBase'
            if version=='old' and base=='facadeBase' and 'mill' in shot:
                tag='millBase'
            if version=='old' and base=='displaysBase' and shot.removeprefix('night').startswith(('deli','parcels','bottles')):
                tag='vendorsBase'
            if config.heritage and version=='new' and shot.startswith(('body','rear')) and int(shot[-2:]) in (3,4,10):
                tag=config.heritage
            folder = work/edition/'.build-tools/test-runs'/tag
            assert 'PASS ' in (folder/'results.txt').read_text(),tag
            src = folder/'Library/Application Support/Godot/app_userdata/Gas City'/(capture+'.png')
            with src.open('rb') as stream:
                assert stream.read(24)[16:]==bytes.fromhex('00000a00000005a0'),src
            target = views/(shot+'-'+version+'.jpg')
            if not target.exists() or target.stat().st_mtime<src.stat().st_mtime:
                pending.append((src,target))
        group.append([shot,title])
    groups.append([label,group])

if config.avenue:
    def cameras(edition,tag):
        log = work/edition/'.build-tools/test-runs'/tag/'results.txt'
        return [line for line in log.read_text().splitlines() if line.startswith('DATA avenue')]
    original = cameras('baseline','avenueBase')
    assert len(original)==24 and original==cameras('current',config.avenue), 'Gust Avenue cameras differ'
    avenue_scenes=[('walk','On foot'),('sedan','City Sedan'),('shop','Across the street'),
                   ('drive','Gust Avenue'),('train','Under the tracks'),
                   ('high','Above the junction'),('city','The city center')]
    for time,scene in [('', 'Day'),('gold','Sunset'),('rain','Night rain')]:
        add('Gust Avenue · '+scene,'avenueBase',config.avenue,
            [('avenue'+time+angle,title) for angle,title in avenue_scenes])
if config.architecture:
    add('Buildings','cityBase',config.architecture,[
        ('office','Grand Avenue offices'),('avenues','Downtown'),('spin','Corner tailor'),
        ('deco','Art Deco laundry'),('restaurant','Late lunch'),('gables','Rooflines'),
        ('warehouse','Warehouse district'),('offices','Bronze transoms'),('tower','GASDAQ'),
        ('sundown','Golden hour'),('business','Financial district in rain')])
if config.suburbs:
    areas = [('cottage','6 Breezy Pines'),('courtyard','Patio house'),
             ('hillvilla','Hill villa'),('townhouse','Townhouse')]
    for index,(kind,name) in enumerate(areas):
        front = [('road','From the road'),('verge','Lawn'),('letter','Mailbox'),('porch','Front step'),
                 ('globe','Lantern'),('bay','Shutters and drapes'),('side','Side window'),
                 ('gable','Roofline'),('return','Air conditioning')]
        weather = [('homesunset','Sunset'),('homeporch','Evening visit'),('homefixture','Wall light'),
                   ('homewindows','Looking in'),('homeroad','Rain')]
        add(name+' exterior','suburbsBase',config.suburbs,
            [(kind+k,title) for k,title in front if (kind,k) not in
             [('townhouse','return'),('hillvilla','globe')]] +
            [(k+str(index),title) for k,title in weather])
    source('porches/Porch Details.blend','Porch details')
    source('porches/Street Numerals.blend','Street numerals')
if config.eaves:
    for time,scene in [('', 'Day'),('gold','Sunset'),('rain','Rain')]:
        add('Roof tiles · '+scene,'coursesBBase',config.eaves,
            [('shingle'+time+'edge','Cottage eaves'),('shingle'+time+'hill','Slate joints'),
             ('frontpeak'+time,'Porch ridge'),('pantile'+time+'pass','Courtyard'),
             ('pantile'+time+'edge','Clay hip tiles'),('pantile'+time+'hill','Terracotta channels'),
             ('shingletall'+time+'pass','Townhouse'),('shingletall'+time+'edge','Townhouse eaves')])
        add('Mansards · '+scene,'coursesBBase',config.dormers or config.eaves,
            [(name+time,title) for name,title in [('roofstreet','Sidewalk'),('dormer','Shopfront'),
                ('dormerbay','Window flashing'),('rooflights','Attic'),('chimneys','Twin pots'),
                ('dormerslate','Slate courses'),('ridge','Across the roof')]])
    source('tiling/Slates and Pantiles.blend','Slate and clay tiles')
    source('attic/Roof Windows.blend','Dormers and chimneys')
if config.moorings:
    add('River · Red tender','berthsBase',config.moorings,[
        ('tenderwalk','From the railing'),
        ('tenderhull','Alongside'),
        ('tenderabove','Inside the hull'),
        ('tenderline','Mooring line'),
        ('tenderbow','Bow'),
        ('tenderfender','Fender'),
        ('tendermotor','Outboard'),
        ('tenderoars','Oars'),
        ('tenderpier','Cleat and coil'),
        ('tenderladder','Access ladder'),
        ('tenderlow','Waterline'),
        ('tenderall','Whole berth')])
    add('River · Blue tender','berthsBase',config.moorings,[
        ('cutterwalk','From the railing'),
        ('cutterhull','Alongside'),
        ('cutterbow','Bow'),
        ('cutterfender','Fender'),
        ('cuttermotor','Outboard'),
        ('cutterabove','Inside the hull'),
        ('cutterall','Whole berth')])
    add('River · Gold tender','berthsBase',config.moorings,[
        ('doryhull','Alongside'),
        ('dorypier','Cleat and coil'),
        ('doryoars','Oars'),
        ('dorylow','Waterline')])
    add('River · Promenade','berthsBase',config.moorings,[
        ('quaypostpost','Lantern pillar'),
        ('quaypostedge','Railing'),
        ('quaypoststreet','Street'),
        ('quaypostbase','Tide line'),
        ('quaypostcourse','Masonry'),
        ('quaypostlamp','Lamp')])
    add('River · River wall','berthsBase',config.moorings,[
        ('dockwallpost','Lantern pillar'),
        ('dockwallstreet','Street'),
        ('dockwallbase','Tide line'),
        ('dockwalllamp','Lamp')])
    add('River · Landing steps','berthsBase',config.moorings,[
        ('ropewalkedge','Railing'),
        ('ropewalkbase','Tide line'),
        ('ropewalkcourse','Masonry')])
    add('River · Sunset','berthsBase',config.moorings,[
        ('tendergoldhull','Red tender · Alongside'),
        ('tendergoldline','Red tender · Mooring line'),
        ('tendergoldmotor','Red tender · Outboard'),
        ('tendergoldoars','Red tender · Oars'),
        ('tendergoldpier','Red tender · Cleat and coil'),
        ('tendergoldlow','Red tender · Waterline'),
        ('cuttergoldall','Blue tender · Whole berth'),
        ('dorygoldhull','Gold tender · Alongside'),
        ('quaypostgoldstreet','Promenade · Street'),
        ('quaypostgoldlamp','Promenade · Lamp'),
        ('dockwallgoldbase','River wall · Tide line'),
        ('ropewalkgoldcourse','Landing steps · Masonry')])
    add('River · Night rain','berthsBase',config.moorings,[
        ('tenderrainhull','Red tender · Alongside'),
        ('tenderrainline','Red tender · Mooring line'),
        ('tenderrainmotor','Red tender · Outboard'),
        ('tenderrainoars','Red tender · Oars'),
        ('tenderrainpier','Red tender · Cleat and coil'),
        ('tenderrainlow','Red tender · Waterline'),
        ('cutterrainall','Blue tender · Whole berth'),
        ('doryrainhull','Gold tender · Alongside'),
        ('quaypostrainstreet','Promenade · Street'),
        ('quaypostrainlamp','Promenade · Lamp'),
        ('dockwallrainbase','River wall · Tide line'),
        ('ropewalkraincourse','Landing steps · Masonry')])
    source('boatyard/River Moorings.blend','River moorings')
if config.bridges:
    span_views=[
        ('approach','Approach'),('crossing','Across the road'),('rail','Bronze railing'),
        ('pier','Cutwater'),('soffit','Under the deck'),('post','Pedestal'),('river','River view'),
        ('span','From above'),('tower','Portal tower'),('crest','Tower lantern'),
        ('truss','Overhead truss'),('cable','Main cable'),('cap','Lamp standard'),
        ('joint','Riveted splice'),('brace','Hangers')]
    daylight=[
        ('suspend','Suspension','approach crossing rail pier soffit post river span tower crest truss cable'),
        ('bow','Tied arch','approach crossing rail pier post river span cap joint brace'),
        ('channel','Girder','approach crossing rail pier soffit post river span cap'),
        ('causeway','North coast','approach crossing river post'),
        ('coastroad','South coast','crossing span')]
    for kind,style,keys in daylight:
        add('Bridges · '+style,'bridgesBase',config.bridges,[(kind+k,t) for k,t in span_views if k in keys.split()])
    for weather,scene in [('gold','Sunset'),('rain','Night rain')]:
        include=['suspendapproach','suspendriver','suspendcrest','suspendtruss','suspendrail',
            'bowriver','bowcrossing','bowjoint','channelriver','channelcap','channelrail','causewaycrossing']
        add('Bridges · '+scene,'bridgesBase',config.bridges,
            [(kind+weather+k,style+' · '+t) for kind,style,keys in daylight for k,t in span_views if kind+k in include])
    source('crossings/River Crossings.blend','River bridges')
if config.trains:
    for route,line in [('windward','Windward'),('crosstown','Crosstown')]:
        views_train=[
            ('arrival','Approach'),('head','Driver’s cab'),('cab','Wipers'),('lamps','Light clusters'),
            ('tail','Red tail lights'),('platform','From the platform'),('closed','Door seals'),
            ('saloon','Looking down the aisle'),('window','Hinged vents'),('seating','Contoured seats'),
            ('strap','Hand straps'),('map','Stops and transfers'),('interior','Car lighting'),
            ('end','Gangway'),('slide39','Doors opening'),('slide66','Step across'),
            ('open','Boarding'),('through','Leaving the car'),('bogie','Wheelsets'),
            ('joint','Between cars'),('side','Car body'),('roof','Cooling fans'),('express','Over the city')]
        add('Metro · '+line,'rollingBase',config.trains,[(route+k,t) for k,t in views_train])
        for weather,sky in [('gold','Sunset'),('rain','Rain')]:
            if route=='crosstown' and weather=='gold':continue
            add('Metro · '+line+' · '+sky,'rollingBase',config.trains,
                [(route+weather+k,t) for k,t in views_train
                 if k in ['arrival','head','lamps','platform','saloon','open','express']])
    source('carriages/Metro Cars.blend','Metro cars')
if config.entrances:
    add('Street entrances','swingRoomBase',config.entrances,[
        ('entrancewatchmaker','Watchmaker'),('entrancehouse','Apartment'),('entranceoffice','Office'),
        ('entrancesign','Independent shop'),('entrancedeli','Delicatessen'),('entrancelaundry','Laundry'),
        ('shopknob','Brass pull'),('keyway','Lock cylinder'),('rosette','Rosette'),
        ('bottomrail','Kick plate'),('entrystep','Sill'),('hingeside','Hinge'),('transom','Header'),
        ('doorpane','Glazing')])
    add('Through the door','swingRoomBase',config.entrances,
        [('swings%02d'%i,'Open %d°'%i) for i in (7,19,33,47,68,87)] +
        [('reverseglass','Interior glazing'),('lobbydoor','From the lobby'),('crashbar','Push bar'),
         ('panicrail','Rail'),('duskbrass','Golden hour'),('entrieswet','Rain'),
         ('handlewet','Wet brass'),('thresholdwet','Threshold at night')])
    source('entrances/Shop Entrances.blend','Door assemblies')
if config.pines:
    add('6 Breezy Pines','pinesBBase',config.pines,[
        ('breezypines','From the sidewalk'),('frontdoor','Plum paint'),('pineslock','Brass lever'),
        ('welcomehome','Letter slot'),('breezy35','Coming home'),('breezy79','Looking in'),
        ('homeinside','From the hall'),('insideknob','Inside handle'),('homewet','Porch lights'),
        ('backlate','After dark')])
if config.homes:
    for prefix,place,example in [('porch','House doors','porch00'),('flat','Apartment doors','flat10')]:
        add(place,'porchBase',config.homes,
            [(prefix+str(i)+'0'+key,'Style %d · %s'%(i+1,title)) for i in range(4)
                for key,title in [('wide','Street'),('','Door')]] +
            [(example+key,title) for key,title in [('lock','Lock'),('panel','Panel moulding'),
                ('upper','Window'),('mail','Letter slot'),('base','Threshold')]] +
            [(prefix+str(i)+'amber','Style %d · Sunset'%(i+1)) for i in (range(4) if prefix=='porch' else (0,2))] +
            [(prefix+str(i)+'wet','Style %d · Rain'%(i+1)) for i in range(4)])
if config.interiors:
    for group,start in [('Apartment windows',0),('Office windows',4)]:
        add(group,'neighboursBase',config.interiors,
            [(key+str(i),'Unit %d · %s'%(i+1-start,scene)) for i in range(start,start+4)
                for key,scene in [('neighbour','Street'),('insidebay','Right bay'),
                    ('returnbay','Left bay'),('neighbourwet','Rain')]])
    source('curtains/Curtains and Blinds.blend','Curtains and blinds')
if config.billboards:
    publication = ['Fartisan Coffee','97.3 The Draft','Butt Mufflers','Silent but Deadly',
                   'Gas City Transit','Dent and Denial','Breeze Market','Air Miles','Dot’s Cakes',
                   'Second Wind Bank','The Windy Inn','Crop Dusting','Toot Class Air']
    add('Street ads','billboardsBase',config.billboards,
        [('adstreet','From the road')] + [('roadad%02d'%i,name) for i,name in enumerate(publication)] +
        [('adgold','The comedy club at sunset'),('adrim','Hinges and rim'),('admetal','Behind the board'),
         ('adbase','Anchor bolts')])
    add('Ads after dark','billboardsBase',config.billboards,
        [('rainad%02d'%i,name) for i,name in enumerate(publication)] + [('adlight','Floodlight grille')])
    source('billboards/Roadside Studio.blend','Product photography')
    source('billboards/Street Advertising.blend','Street advertising')
if config.independent:
    names_by_id = {0:'The Wind Section',1:'Holy Crepe',2:'Whiff & Chips',4:'Hair Today, Gone Tootmorrow',
        7:'Spare a Square',10:'Cut Loose',12:'Blame the Dog',14:'Gust in Time',16:'Pour Decisions',17:'Farts & Crafts',
        18:'Draft Picks',21:'Smoke Signals',23:'The Big Squeeze',25:'Up in Smoke',26:'Passed Tense',
        28:'Two Left Feet',31:'Cheeky Ink',33:'Pipe Dreams',36:'Air Mail',37:'No Hard Feelings',38:'Dent & Run',
        41:'Puff Piece',43:'Gone with the Wind',46:'Mind the Gap',48:'The Drafting Table',50:'License to Spill',
        51:'Can of Worms',55:'In a Pickle',57:'Rump Roast',59:'Good Vibrations',60:'The Little Dipper',
        61:'Pressure Drop',62:'Hush Money',63:'Toot Suite'}
    add('Independent shops','indieBase',config.independent,
        [('indie%02d'%i,names_by_id[i]) for i in (14,17,1,2,4,7,12,16,21,26,33,37,38,41,43,46,50,51,55,57,59,60,61,62,63)])
    add('Display shelves','indieBase',config.independent,
        [('shelf%02d'%i,names_by_id[i]) for i in (63,1,4,7,16,18,28,36,46,57,60)])
    add('Shops in the rain','indieBase',config.independent,
        [('strip%02d'%i,names_by_id[i]) for i in (14,0,2,25,36,43,48,57,60)])
    source('loading/Independent Shops.blend','Shop merchandise')
if config.loading:
    add('Warehouse district','goodsBBase',config.loading,[
        ('freightcase','Straps and stencils'),('consignment','Pine case'),('stack','Lid joints'),('cleat','End grain'),
        ('goods00','Sound equipment'),('goods01','Crêperie'),('goods02','Fish fry'),('goods03','Balloon shop'),
        ('goods04','Barbershop'),('goods06','Bureau of Toots'),('goods07','Paper goods'),('goods08','Bus depot'),
        ('goods09','Knife sharpener'),('goods11','Butt Mufflers'),('goods12','Air Biscuit Express'),
        ('goods13','Smelt & Delt'),('shutterbay','Entrance'),('siding','Door jamb'),('shipping','Last orders'),
        ('casewet','Damp timber'),('loadingwet','Evening delivery')])
    source('loading/Warehouse Joinery.blend','Warehouse fittings')
if config.rail:
    add('Elevated railway','railFinalBase',config.rail,[
        ('elevated','Windward line'),('trestle','Riveted frame'),('ironbase','Concrete footing'),('ragbolt','Anchor bolt'),
        ('chevron','Reflector'),('web','Flanges'),('bracket','Knee brace'),('support','Gusset plate'),
        ('bridgebeam','Crosshead'),('bearing','Bearing pad'),('shortbeam','Single support'),('linebase','Crosstown line'),
        ('underpass','From below'),('truss','Diagonal braces'),('highline','High crossing'),('overhead','Over the road'),
        ('warmpier','Evening light'),('wetsteel','Rain on steel'),('nighttrain','After dark')])
    add('Rails and sleepers','railFinalBase',config.rail,[
        ('trackway','Towards the station'),('ballast','Crushed stone'),('sleeper','Timber grain'),
        ('fastclip','Folded spring plate'),('spikes','Rail foot'),('tread','Running surface'),
        ('spandrel','Side girder'),('stringer','Web splice'),('trackedge','Amber marker'),
        ('eveningline','Sunset'),('wettrack','Wet rail'),('spanlight','Night marker')])
    source('viaduct/Railway Columns.blend','Railway columns')
    source('viaduct/Elevated Track.blend','Elevated track')
    source('viaduct/Track Ballast.blend','Track ballast')
if config.stations:
    add('Street lifts','stationsBBase',config.stations,[
        ('stationa','Buns Square'),('stationb','City Hall'),('stationc','Junction'),('liftbutton','Call button'),
        ('liftdoor','Steel doors'),('liftname','Name panel'),('shaft','Windward tower'),('metrolift','Crosstown tower'),
        ('firstfloor','Smoked glass'),('metrogold','Afternoon sun'),('metrorain','Windward at night'),
        ('metrodark','Crosstown in rain')])
    add('Platforms','stationsBBase',config.stations,[
        ('platforma','Buns Square'),('platformb','City Hall'),('hub','Junction'),('seats','Waiting area'),
        ('seatpan','Moulded shells'),('footrest','Seat supports'),('tactile','Tactile strip'),('stepback','Platform edge'),
        ('stationboard','Suspended sign'),('waiting','Route colours'),('canopy','Canopy post'),('standlight','Ceiling lights'),
        ('raisedroof','Standing seams'),('platformside','Handrails'),('express','Windward train'),('metroexit','Lift doors'),
        ('upperentry','Exit sign'),('topbay','Upper landing'),('lateplatform','Afternoon at City Hall'),
        ('nightboard','Lit sign'),('lasttrain','Junction after dark'),('seatwet','Under cover'),('afterservice','In the rain')])
    source('concourse/Metro Stations.blend','Metro stations')
if config.gates:
    add('Restaurant entrances','gatesBase',config.gates,[
        ('drawbridge','Slider Palace'),('rampart','Tower'),('frontlogo','Castle relief'),('frontcrown','Coping stones'),
        ('tacobell','Taco Hut'),('tacogate','Hut entrance'),('tacocrest','Enamel hut'),('chime','Illuminated ring'),
        ('takeaway','At the door'),('drivein','Late shift'),('midnight','Last orders'),('gatewet','In the rain')])
if config.diners:
    add('Ceramic walls','dinerFinalBase',config.diners,[
        ('slidershop','Slider Palace'),('tacoshop','Taco Hut'),('belltakeout','Around the corner'),
        ('slidertile','Glazed ivory'),('sliderglaze','Blue inlay'),('sliderlow','Base courses'),
        ('tacotile','Terracotta'),('tacoglaze','Plum inlay'),('slidersoaked','Wet ivory'),('tacosoaked','Wet terracotta')])
    add('Restaurant trim','dinerFinalBase',config.diners,[
        ('slidercorner','Curved pier'),('tacocorner','Canopy returns'),('sliderpillar','Running bond'),
        ('tacopillar','Corner bands'),('sliderbadge','Castle badge'),('tacobadge','Hut badge'),
        ('sliderneon','Blue cabinet'),('taconeon','Plum cabinet'),('sliderroof','Battlements'),
        ('sliderpeak','Masonry cap'),('sliderlip','Roof edge'),('sliderbrow','Canopy lights'),
        ('tacobrow','Brass trim'),('slidercounter','Entrance'),('slidersky','From above'),
        ('sliderhour','Evening service'),('tacohour','Dusk'),('sliderstorm','Rain at the castle'),
        ('tacostorm','Rain at the hut'),('sliderlight','Blue neon'),('tacolight','Pink neon')])
    source('stoneware/Fired Stoneware.blend','Fired stoneware')
    source('diners/Diner Exteriors.blend','Diner exteriors')
if config.elevations:
    add('Display cases','sidesBase',config.elevations,[
        ('retailcase','Streamline trim'),('towncase','Timber and brass'),('cafecase','Green lacquer'),
        ('freightcase','Freight district'),('civiccase','Office windows'),('castlecase','Blue checkerboard'),
        ('bellcase','Plum and ivory'),('retailpost','Reeded glass'),('freighttrim','Direction plate'),
        ('retaildusk','Gust Avenue at dusk'),('retailrain','Rain at the tailor'),('civicrain','Art Deco lighting'),
        ('cafeneon','After closing')])
    add('Shop elevations','sidesBase',config.elevations,[
        ('retaillane','Tailor'),('townlane','Merchant block'),('cafelane','Cafe'),
        ('freightlane','Warehouse'),('civiclane','Financial district'),('desklane','Shop by the station'),
        ('castlelane','Diner'),('belllane','Rear of the restaurant'),('townside','Early evening'),
        ('castlerain','After dark'),('bellrain','Rear lights')])
    source('cabinets/Shop Displays.blend','Display cases')
if config.service:
    add('Wall fans','serviceBase',config.service,[
        ('aircon','Wall condenser'),('airblade','Blades and wire guard'),('aircoil','Housing and end grille'),
        ('airdisconnect','Fused switch'),('airside','Intake'),('airmount','Supports'),('airgrille','Factory finish'),
        ('airplant','Loading bay'),('airoffice','Office equipment'),('airdiner','Behind the diner'),
        ('airdesk','Police entrance clearance'),('airgold','Dusk'),('airrain','Wet steel'),('airnight','Indicator light')])
    source('cabinets/Wall Condenser.blend','Wall condenser')
if config.furniture:
    add('Street names','streetkitBase',config.furniture,[
        ('namescorner','Gust Avenue and Puff Street'),('names','Central Gas City'),('namesback','Opposite lane'),
        ('namesclamp','Rolled edges'),('namesfoot','Cast base'),('namesdrive','Through the intersection'),
        ('nameswet','Reflective enamel in the rain')])
    add('Park benches','streetkitBase',config.furniture,[
        ('seat','Outside the tailor'),('seatarm','Walnut and iron'),('seatplate','Dedication'),
        ('seatlegs','Cast feet'),('seatback','Slat ends'),('seatwalk','On the sidewalk'),
        ('seatgold','Sunset'),('seatnight','After a shower')])
    add('The Evening Draft','streetkitBase',config.furniture,[
        ('paperbox','Street edition'),('paperprint','Today’s headline'),('paperdoor','Coin return'),
        ('paperhinge','Door hinge'),('paperdusk','Late edition'),('papernight','Reading light')])
    add('Street bins','streetkitBase',config.furniture,[
        ('dustbin','Recycling'),('binlid','Recessed lid'),('binlabel','Empty promises'),
        ('binhinge','Hinges'),('bingold','Sunset'),('binrain','Rain on enamel')])
    add('Street planters','streetkitBase',config.furniture,[
        ('streetbed','Corner garden'),('streetbededge','Cut stone and brass'),('streetbedside','Cast sunrise'),
        ('palmsoil','Palm bed'),('bedwalk','Approaching the corner'),('streetbedwet','Wet limestone')])
    source('streetkit/Street Names and Seating.blend','Benches and street names')
    source('streetkit/Evening Draft and Street Bins.blend','News and bins')
    source('streetkit/Corner Planter.blend','Tree planter')
if config.impacts:
    add('After impact','impactBase',config.impacts,[
        ('flyingbench','Tumbling seat'),('downbench','Resting on the slats'),('flyingsign','Crossing the street'),
        ('downsign','Straddling the curb'),('flyingbin','Side impact'),('downbin','After the bounce'),
        ('flyingpaper_rack','Loose newspaper box'),('downpaper_rack','A lucky landing')])
if config.airship:
    add('The Draft','airCBase',config.airship,[
        ('onair','Broadcast district'),('airspawn','From the street'),('airtrain','Junction station'),
        ('airad','97.3 over downtown'),('airprofile','Lettering and fabric'),('airreverse','Port side'),
        ('airfront','Nose mooring'),('airtop','Above the tracks'),('airtail','Tail assembly'),
        ('airfin','Rudder and stripes'),('airbridge','Gondola'),('aircabin','Glazing and skids'),
        ('airport','Port propeller'),('airbelly','Looking up'),('airgold','Sunset flight'),('airlight','Evening light'),
        ('airnight','After dark'),('airrain','Rain on the cabin')])
    source('airship/Broadcast Airship.blend','Broadcast airship')
    source('airship/The Draft.blend','Station lettering')
if config.advertising:
    add('Corner signs','adFinalBase',config.advertising,[
        ('signroad','Spin Doctors'),('signcorner','Looking up'),('signface','Lettering'),
        ('signdrum','Washer door'),('signtube','Glass and metal'),('signbase','Lamp sockets'),
        ('signhinge','Wall brackets'),('signhigh','Coffee shop'),('signbean','Steaming cup'),
        ('signfly','Frequent Flyers'),('signglass','Draft Dodgers'),('signplay','Grand Arcade'),
        ('signtrade','Exchange Tower'),('signgold','Last light'),('signwet','Rainy corner'),
        ('signnight','Neon tubes'),('signrain','Night wash')])
    add('Diner roofs','adFinalBase',config.advertising,[
        ('dinercorner','From the street'),('dinerroof','The slider'),('dinertop','Sesame seeds'),
        ('dinerbun','Folded leaves'),('dinerpost','Anchors and gussets'),('dinergold','Golden hour'),
        ('dinerlight','Backlighting'),('dinerstreet','Midnight stop')])
    source('advertising/Corner Neons.blend','Corner signs')
    source('advertising/Diner Slider.blend','Diner sculpture')
if config.offices:
    add('Towers','roofBase',config.offices,[
        ('quay','Quay'),('terminal','Terminal'),('arcade','Arcade'),
        ('exchange','Exchange'),('marine','Marine'),('plaza','Plaza'),
        ('arcaderoof','Clipped corners'),('marinepier','Marine sunshades'),
        ('terminalpier','Terminal lintels'),('exchangepier','Gazing into the Exchange'),
        ('terminalstreet','From the pavement'),('duskflyover','The evening commute'),
        ('nightquay','Quay in the rain'),('nightmarine','Late meetings')])
    source('offices/Offices.blend','Office towers')
if config.decks:
    add('Rooftops','deckBase',config.decks,[
        ('reserve','Rain reserve'),('reserveview','Overflow pipe'),
        ('extractor','Exhaust only'),('skylight','Factory roof'),
        ('loomabove','The mill'),('bankdeck','Condenser banks'),
        ('marineabove','The railway'),('exchangedeck','Fans and antenna'),
        ('exchangesurface','Roofing felt'),('rainexchangesurface','Rain on the roof'),
        ('rainextractor','Louvres'),('duskreserveview','Copper at dusk'),
        ('nightskylight','Night shift'),('nightplazadeck','Obstruction lights')])
    source('mechanical/Roof Plant.blend','Roof equipment')
    source('membrane/Roofing.blend','Roofing felt')
if config.signals:
    add('Signals','signalBase',config.signals,[
        ('signal','By the park'),('green','Go'),('amber','Amber'),('red','Stop'),
        ('visor','Visors'),('walk','Walk'),('clearance','Countdown'),('crosswalk','Across the street'),
        ('anchor','Curb indicator'),('streetlamp','Lamp arm'),('sunvisor','Sunset'),
        ('rainwalk','Rain on glass'),('wetsoffit','Under the lamp'),('rainstreet','At night')])
    source('signals/Crossing Signals.blend','Crossing signals')
if config.streetlights:
    add('Streetlights','lampBase',config.streetlights,[
        ('townsupport','Cast arm'),('townpost','Downtown'),('townstud','Service panel'),
        ('nightpost','The night shift'),('nightcase','Prismatic lens'),('boulevard','The boulevard'),
        ('outreach','Highway arm'),('highglass','Under the glass'),('shoulder','On the bend'),
        ('duskarm','At sundown'),('nightglass','After dark'),('nightroadside','Roadside lights')])
    source('streetlights/Street Lighting.blend','Street lighting')
if config.trees:
    add('Trees','treeBase',config.trees,[
        ('spray0','In front of the tailor'),('fork0','Under the branches'),('tips0','Laurel'),
        ('spray1','Pachira'),('tips1','New shoots'),('spray2','Jacaranda'),('tips2','Leaflets'),
        ('gate','Bark in sunlight'),('jardins','Behind the houses'),('shade','Riverside shade'),
        ('summer','The park at dusk'),('nightwood','Night in the city')])
    source('trees/Street Trees.blend','Street trees')
if config.flowers:
    add('Flowers','bedBase',config.flowers,[
        ('gardenwall0','The fountain'),('bed0','Scarlet rosettes'),('bloom1','Golden rosettes'),
        ('bed2','Rose rosettes'),('petals0','Duck Marigold'),('gardenpath0','Along the path'),
        ('petals1','Bureaucratic Lavender'),('gardenpath1','Plant labels'),('petals2','Appeal Poppy'),
        ('gardenpath2','Poppy bed'),('flowerwalk','At the bend'),('rosebed','Evening'),('wetbed','After rain')])
    source('flowers/City Gardens.blend','City gardens')
if config.palms:
    add('Palms','palmBase',config.palms,[
        ('palmstreet','At the crossing'),('palmrow','The park'),('palmstem','Growth rings'),
        ('palmroots','Root collar'),('fruit','Coconuts'),('palmlight','Beneath the canopy'),
        ('palmfan','Folded leaves'),('palmfronds','Fronds'),('palmabove','Over the fountain'),
        ('palmsunset','Palm silhouettes'),('palmglow','Backlight'),('palmrain','Rain in the park')])
    source('palms/Coconut Palm.blend','Coconut palm')
if config.skyline:
    add('Skyline','beltBase',config.skyline,[
        ('eastline','Across the river'),('district','The avenue'),('uppercity','Above the bridge'),
        ('bayline','Bayfront offices'),('northbank','North bank'),('ringroad','On the water'),
        ('site00bay','Brick arches'),('site01bay','Mill windows'),('site04bay','Cut stone'),
        ('site07bay','Apartment windows'),('site08bay','Curtain wall'),('site12bay','Bronze glass'),
        ('site14bay','Glazing bars'),('site08cap','Mechanical floor'),('site12cap','Louvres'),
        ('site14cap','Rooftop plant'),('site15cap','Service path'),('duskuppercity','Sunset across the tracks'),
        ('nightdistrict','The avenue after dark'),('nightsite00','Fire escape'),
        ('nightsite04','Window lights'),('nightuppercity','Skyline in the rain')])
    source('profile/Window Profiles.blend','Window sections')
    source('edges/Parapets.blend','Parapets and grilles')
if config.equipment:
    add('Equipment','ductBase',config.equipment,[
        ('plant','Across the deck'),('fan','Three fans'),('stack','Exhaust stack'),
        ('rainplant','Collecting rain'),('nightplant','Night shift')])
    source('airhandler/Air Handler.blend','Air handler')
if config.windows:
    add('Windows','facadeBase',config.windows,[
        ('seaside','Balcony garden'),('brownstone','Brownstone'),('mansard','Timber shutters'),
        ('mill','Factory sash'),('civic','Granite and bronze'),('seasideside','Terracotta'),
        ('nightseaside','After the rain'),('nightbrownstone','Reading light'),
        ('nightmill','Night shift')])
    source('casements/Casements.blend','Upper windows')
    source('windowboxes/Window Boxes.blend','Window boxes')
if config.pavilion:
    add('Glass','curvedBase',config.pavilion,[
        ('suits','The tailor’s showcase'),('washer','Spin cycle'),('villa','Curved glass'),('return','Window return'),('canopy','The tailor’s balcony'),
        ('streetview','Pavilion from the street'),('duskvilla','Golden hour'),
        ('nightreturn','Closing time'),('nightvilla','Rooftop lights')])
if config.shops:
    add('Shops','displaysBase',config.shops,[
        ('roaster','Coffee counter'),('travel','Travel agency'),('grill','Diner'),
        ('tailoring','Tailor'),('machinesangle','Laundry'),('parcels','Parcel counter'),
        ('bottles','Bottle shop'),('delifront','Silent But Deli'),
        ('nightroasterfront','Night café'),('nightmachinesfront','Late wash'),
        ('nightdelifront','Overtime at the deli')])
    source('shopfront/Storefront.blend','Shopfront hardware')
    source('shops/Displays.blend','Shop interiors')
if config.paving:
    add('Roads','edgeBase',config.paving,[
        ('surface','Road surface'),('stripe','Paint wear'),('inlet','Storm drain'),
        ('hatch','Manhole cover'),('apron','Kerb ramp'),('pavement','Paving slabs'),
        ('stops','Parking stops'),('along','Street level'),('markings','Lane markings'),
        ('wetdrain','Rain at the kerb'),('wetstreet','Wet asphalt')])
    source('aggregate/Aggregate.blend','Asphalt aggregate')
    source('foundry/Foundry.blend','Cast iron')
    source('curbs/Pavement.blend','Pavement')
if config.headlights:
    add('Headlights','fleetDayBase',config.headlights,[(f'nose{i:02d}',title) for i,title in enumerate(names)])
if config.fleet_rain:
    for label,prefix in [('Front','body'),('Headlights','nose'),('Rear','rear')]:
        add(label+' · Night rain','fleetRainBase',config.fleet_rain,
            [(f'{prefix}{i:02d}',title) for i,title in enumerate(names)])
if config.heritage:
    source('heritage/Heritage.blend','Wagon and beater fittings')
if config.fleet:
    source('coach/Coachwork.blend','Bodywork')
    for category,prefix in [('Front','body'),('Rear','rear')]:
        add(category,'fleetBase',config.fleet,[(f'{prefix}{i:02d}',title) for i,title in enumerate(names)])
add('Wheels','fleetBase',config.wheels,[(f'rim{i:02d}',title) for i,title in enumerate(names)])
source('wheels/Wheels.blend','Wheels')
# Validate every bookmark and matched source before replacing any of the views.
for src,target in pending:
    subprocess.run(['sips','-s','format','jpeg','-s','formatOptions','95',str(src),
                    '--out',str(target)],check=True,stdout=subprocess.DEVNULL)
for f in ('BarlowCondensed-BlackItalic.ttf','barlow-OFL.txt'):
    shutil.copyfile(root/'assets/type'/f,views/f)
template = (here/'gallery.html').read_text()
template = template.replace('<!--blends-->',''.join(blends))
(dest/'index.html').write_text(template.replace('/*groups*/',json.dumps(groups,ensure_ascii=False)))
print('PASS gallery',sum(len(g[1]) for g in groups),'pairs')
