# Source list for Places.json. Run: python3 scripts/places.py
# id|name|area|lat|lon|kind|exposure 0-2|hours|effort 1-3|dog|kids|paid|months|blurb|tip
import json, os
ROWS = """
giants-causeway|Giant's Causeway|Bushmills|55.2407|-6.5115|coast|2|3|2|1|1|0||Walk out over the hexagonal stones, then take the cliff path up for the view back down.|Go early or late in the day, when the coach parties have gone.
dunluce-castle|Dunluce Castle|Portrush|55.2110|-6.5795|castle|2|1.5|1|1|1|1||Ruined clifftop castle with the sea crashing underneath.|Pairs well with a walk on Whiterocks beach, a few minutes away.
whiterocks|Whiterocks Beach|Portrush|55.2058|-6.6123|coast|2|2|1|1|1|0||White limestone cliffs, caves and a long flat walk on the sand.|Walk west and you end up in Portrush for food.
portstewart-strand|Portstewart Strand|Portstewart|55.1696|-6.7454|coast|2|2.5|1|1|1|0||Two miles of golden sand backed by high dunes.|The town promenade is good for ice cream afterwards.
mussenden|Mussenden Temple and Downhill|Castlerock|55.1678|-6.8110|castle|2|2.5|2|1|1|1||A tiny domed library on the cliff edge, with a ruined mansion behind it.|Drop down to Downhill beach afterwards for the view back up.
carrick-a-rede|Carrick-a-Rede|Ballintoy|55.2395|-6.3324|coast|2|2|2|1|1|1||Rope bridge to a small island that fishermen once used.|The bridge closes in high wind and can sell out, so book first.
ballintoy-harbour|Ballintoy Harbour|Ballintoy|55.2437|-6.3693|coast|2|1.5|1|1|1|0||Small working harbour with sea stacks, rock pools and a coast path.|Follow the path west to reach Whitepark Bay.
fair-head|Fair Head|Ballycastle|55.2240|-6.1403|mountain|2|3|2|0|0|0||High cliffs with Rathlin and Scotland across the water.|Private farmland: keep dogs at home and stay well back from the edge.
glenariff|Glenariff Forest Park|Waterfoot|55.0195|-6.1241|forest|1|3|2|1|1|0||Waterfall boardwalk through a mossy gorge.|Even better the day after rain, when the falls are full.
cushendun|Cushendun|Glens of Antrim|55.1252|-6.0423|coast|1|2|1|1|1|0||White cottages, a quiet beach and red sea caves.|The caves are a short walk south of the village.
slemish|Slemish|Broughshane|54.8813|-6.0974|mountain|2|2|3|1|1|0||A short, steep climb up a volcanic plug with a huge view.|It gets slippery when wet, so wear proper boots.
gleno|Glenoe Waterfall|Larne|54.7994|-5.8322|forest|0|1|1|1|1|0||A small, pretty waterfall in a wooded glen.|Quick stop, so team it up with Larne or Whitehead.
carrickfergus-castle|Carrickfergus Castle|Carrickfergus|54.7134|-5.8065|castle|1|1.5|1|0|1|1||Norman castle on the harbour, with 800 years of history.|Walk the marina afterwards.
blackhead-path|Blackhead Path|Whitehead|54.7660|-5.6919|coast|2|2|2|1|1|0||Coast path to a clifftop lighthouse, with steps and little bridges.|Do it as a loop and come back over the top.
cave-hill|Cave Hill|Belfast|54.6496|-5.9472|mountain|2|3|3|1|1|0||The climb to McArt's Fort, with all of Belfast below you.|Start from Belfast Castle.
divis|Divis and the Black Mountain|Belfast|54.6020|-6.0322|mountain|2|2.5|2|1|1|0||Open moorland above the city, with views to Scotland on a clear day.|It's always colder up there than you expect.
colin-glen|Colin Glen Forest Park|Belfast|54.5727|-6.0288|activity|0|3|2|1|1|1||Alpine coaster, zip line and river walks on the edge of the city.|Book the rides ahead at weekends.
belfast-botanic|Botanic Gardens and Palm House|Belfast|54.5835|-5.9336|garden|0|1.5|1|1|1|0||Victorian glasshouse, tropical ravine and rose garden.|The Ulster Museum is in the same park if it rains.
belfast-zoo|Belfast Zoo|Belfast|54.6571|-5.9415|animals|1|3|2|0|1|1||Hillside zoo with views over Belfast Lough.|It's steep, so start at the top and work down.
crawfordsburn|Crawfordsburn Country Park|Helen's Bay|54.6674|-5.7276|coast|1|2.5|1|1|1|0||Wooded glen, waterfall and two beaches in one loop.|Follow the coast path either way, to Bangor or Holywood.
mount-stewart|Mount Stewart|Greyabbey|54.5516|-5.6020|garden|0|3|1|1|1|1||One of the best gardens in Britain or Ireland, on the edge of Strangford Lough.|The lake walk is lovely even in winter.
scrabo|Scrabo Country Park|Newtownards|54.5772|-5.7182|mountain|2|1.5|2|1|1|0||Short climb to a landmark tower above Strangford Lough.|Good for a quick sunset trip.
nendrum|Nendrum Monastery|Mahee Island|54.4993|-5.6458|castle|1|1.5|1|1|1|0||Early monastery ruins on an island, reached by causeways.|One of the quietest spots on the lough.
castle-espie|Castle Espie Wetland Centre|Comber|54.5311|-5.6937|animals|1|2.5|1|0|1|1||Wetland reserve on Strangford Lough with hides and ducks to feed.|Autumn and winter bring thousands of Brent geese.
castle-ward|Castle Ward|Strangford|54.3730|-5.5788|castle|0|3|1|1|1|1||Odd two-faced mansion, farmyard and lough-shore trails.|The farmyard was Winterfell in Game of Thrones.
tyrella|Tyrella Beach|Clough|54.2517|-5.7481|coast|2|2|1|1|1|0||Wide sandy beach with the Mournes along the skyline.|Easy, flat walking.
murlough|Murlough Nature Reserve|Dundrum|54.2392|-5.8413|coast|2|2.5|1|1|1|0||Boardwalks over ancient dunes to a beach under Slieve Donard.|Newcastle is five minutes away for food.
newcastle|Newcastle and the Promenade|Newcastle|54.2101|-5.8905|town|1|2.5|1|1|1|0||Seaside town where the Mournes meet the sea.|Walk the promenade to the harbour, then get an ice cream.
tollymore|Tollymore Forest Park|Bryansford|54.2259|-5.9399|forest|0|3|2|1|1|0||Riverside paths, stone bridges and stepping stones.|The red-marked river trail takes in the best of it.
castlewellan|Castlewellan Forest Park|Castlewellan|54.2597|-5.9516|forest|0|3|1|1|1|0||Lake loop, arboretum, and one of the world's largest hedge mazes.|Leave more time for the maze than you think.
slieve-donard|Slieve Donard|Newcastle|54.1802|-5.9210|mountain|2|5|3|1|0|0||Northern Ireland's highest mountain, up the Glen River path.|Only on a clear, calm day, with a map and an early start.
silent-valley|Silent Valley Reservoir|Kilkeel|54.1420|-6.0029|forest|1|2.5|1|0|1|0||Easy walks between reservoirs, deep in the Mournes.|Check the gate closing time before you set off walking.
kilbroney|Kilbroney Park|Rostrevor|54.0948|-6.1917|forest|1|2.5|2|1|1|0||Narnia trail, tall trees and the Cloughmore stone over the lough.|The walk up to the big stone is worth it.
slieve-gullion|Slieve Gullion Forest Park|Killeavy|54.1140|-6.4244|forest|1|3|2|1|1|0||Giant's Lair story trail, forest drive and a mountaintop cairn.|The forest drive has great views if legs are tired.
gosford|Gosford Forest Park|Markethill|54.3065|-6.5147|forest|0|2.5|1|1|1|0||Castle, deer, rare-breed animals and big old trees.|There's a good play park too.
oxford-island|Oxford Island|Craigavon|54.4893|-6.3658|animals|1|2|1|1|1|0||Flat lough-shore paths and bird hides on Lough Neagh.|Bring binoculars.
hillsborough|Hillsborough Castle and Gardens|Hillsborough|54.4631|-6.0891|garden|0|3|1|1|1|1||A hundred acres of royal gardens, with the village on the doorstep.|The forest park lake across the village is a good extra walk.
rowallane|Rowallane Garden|Saintfield|54.4462|-5.8280|garden|0|2|1|1|1|1||Informal garden with rhododendrons and rocky outcrops.|Best in spring, when the azaleas are out.
antrim-castle-gardens|Antrim Castle Gardens|Antrim|54.7181|-6.2247|garden|0|2|1|1|1|0||Formal canals, a Norman motte and riverside walks.|You can keep walking along the river to Lough Neagh.
dark-hedges|The Dark Hedges|Armoy|55.1347|-6.3816|forest|0|0.75|1|1|1|0||Twisted beech tunnel over a country road.|Go near sunset. Quick stop, so carry on to the coast.
roe-valley|Roe Valley Country Park|Limavady|55.0214|-6.9318|forest|0|2.5|1|1|1|0||River gorge with old mills and woodland paths.|Kids love the footbridges.
benone|Benone Strand|Limavady|55.1640|-6.8800|coast|2|2|1|1|1|0||Seven miles of sand under the Binevenagh cliffs.|Drive up to Binevenagh lake afterwards for the view.
gortin-glen|Gortin Glen Forest Park|Omagh|54.6842|-7.2461|forest|1|2.5|2|1|1|0||Sperrins forest with trails, deer and a scenic drive.|Close to the Ulster American Folk Park.
beaghmore|Beaghmore Stone Circles|Cookstown|54.7014|-6.9390|castle|2|1|1|1|1|0||Seven Bronze Age stone circles out on the moor.|Dark skies make this a good one to stay late for.
cuilcagh|Cuilcagh Boardwalk|Florencecourt|54.2535|-7.8130|mountain|2|4|3|0|0|0||Boardwalk over blanket bog and a staircase to the summit.|Book parking ahead at busy times.
florence-court|Florence Court|Enniskillen|54.2582|-7.7306|garden|0|2.5|1|1|1|1||Georgian house, walled garden and the mother of all Irish yews.|Cuilcagh and the Marble Arch Caves are close by.
castle-archdale|Castle Archdale|Irvinestown|54.4786|-7.7309|forest|0|2.5|1|1|1|0||Lough Erne shore walks with wartime flying boat history.|Bikes are the best way to see it.
derry-walls|Derry City Walls|Derry~Londonderry|54.9950|-7.3220|town|1|2.5|1|1|1|0||A full loop on top of 400-year-old walls, then over the Peace Bridge.|Allow time for the Guildhall windows.
titanic-belfast|Titanic Belfast|Belfast|54.6081|-5.9098|museum|0|3|1|0|1|1||The ship's story, told on the slipway where she was built.|Your ticket normally includes SS Nomadic next door.
ulster-museum|Ulster Museum|Belfast|54.5822|-5.9353|museum|0|2|1|0|1|0||Dinosaurs, a mummy, Armada treasure and art, all free.|Closed on Mondays.
w5|W5|Belfast|54.6046|-5.9150|activity-in|0|3|1|0|1|1||Hands-on science centre with several floors of things to push and pull.|Best booked ahead on wet weekends.
crumlin-road-gaol|Crumlin Road Gaol|Belfast|54.6095|-5.9422|museum|0|2|1|0|0|1||Victorian prison with cells, a tunnel and plenty of stories.|There's a whiskey distillery in one wing.
st-georges-market|St George's Market|Belfast|54.5961|-5.9216|town-in|0|1.5|1|0|1|0||Victorian market hall full of food stalls, crafts and live music.|Go hungry. It winds down mid-afternoon.
ulster-transport-museum|Ulster Transport Museum|Cultra|54.6551|-5.8032|museum|0|2.5|1|0|1|1||Steam engines, trams, a DeLorean and plenty of old cars.|Closed on Mondays.
ulster-folk-museum|Ulster Folk Museum|Cultra|54.6468|-5.7936|museum|0|3|1|1|1|1||Wander a rebuilt old Ulster town with fires lit and crafts on show.|You're outside between buildings, so bring a coat.
north-down-museum|North Down Museum|Bangor|54.6559|-5.6687|museum|0|1.5|1|0|1|0||Small free museum behind Bangor Castle, beside a walled garden.|Walk down to the marina for food.
exploris|Exploris Aquarium|Portaferry|54.3817|-5.5490|animals-in|0|2|1|0|1|1||Aquarium and seal sanctuary at the mouth of Strangford Lough.|Take the little car ferry over from Strangford.
down-museum|Down County Museum|Downpatrick|54.3287|-5.7203|museum|0|1.5|1|0|1|0||Old county gaol with cells and a thousand-year-old high cross.|St Patrick's grave is a short walk away. Check it's open at weekends.
armagh-planetarium|Armagh Planetarium|Armagh|54.3520|-6.6487|activity-in|0|2|1|0|1|1||Full-dome space shows, with the observatory grounds outside.|Book your show before you travel.
marble-arch-caves|Marble Arch Caves|Florencecourt|54.2585|-7.8132|activity-in|0|2|2|0|1|1|3,4,5,6,7,8,9,10|Guided walk through underground rivers and caverns.|Tours can stop after very heavy rain, so ring ahead.
enniskillen-castle|Enniskillen Castle Museums|Enniskillen|54.3461|-7.6450|museum|0|2|1|0|1|1||Riverside castle with two museums inside.|Check weekend hours in winter.
american-folk-park|Ulster American Folk Park|Omagh|54.6612|-7.3336|museum|0|3|1|1|1|1||Follow the emigrants' journey from thatched cottage to log cabin.|Partly outdoors, so bring a coat. Closed on Mondays.
tower-museum|Tower Museum|Derry~Londonderry|54.9973|-7.3208|museum|0|2|1|0|1|1||The city's story, an Armada shipwreck and a rooftop view.|Right beside the walls and the Guildhall.
seamus-heaney|Seamus Heaney HomePlace|Bellaghy|54.8079|-6.5211|museum|0|1.5|1|0|0|1||Warm, clever exhibition on the poet, in the village he came from.|His grave is in the churchyard along the road.
""".strip().splitlines()
out=[]
for r in ROWS:
    f=r.split("|"); assert len(f)==15,(len(f),r[:40])
    indoor=f[5].endswith("-in") or f[5]=="museum"
    out.append(dict(id=f[0],name=f[1],area=f[2],lat=float(f[3]),lon=float(f[4]),kind=f[5].replace("-in",""),indoor=indoor,exposure=int(f[6]),hours=float(f[7]),effort=int(f[8]),dogs=f[9]=="1",kids=f[10]=="1",paid=f[11]=="1",months=[int(x) for x in f[12].split(",") if x],blurb=f[13],tip=f[14]))
assert len({p["id"] for p in out})==len(out)
p=os.path.join(os.path.dirname(__file__),"..","Sources","Resources","Places.json")
json.dump(out,open(p,"w"),indent=1,ensure_ascii=False)
print(len(out),"places,",sum(x["indoor"] for x in out),"indoor")
