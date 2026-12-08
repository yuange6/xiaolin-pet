class_name PetCatalog
extends RefCounted
const OUTFITS=[
 {"id":"knit","name":"奶霜针织裙","file":"knit","kind":"outfit","season":"winter","style":"cozy","hair":"原装长卷发"},
 {"id":"stars","name":"星夜披风","file":"stars","kind":"outfit","season":"winter","style":"cool","hair":"原装长卷发"},
 {"id":"sakura","name":"樱雪小和服","file":"sakura","kind":"outfit","season":"spring","style":"sweet","hair":"原装长卷发"},
 {"id":"sailor","name":"海盐水手服","file":"sailor","kind":"outfit","season":"summer","style":"fresh","hair":"原装长卷发"},
 {"id":"spring","name":"春樱轻衫","file":"spring","kind":"outfit","season":"spring","style":"sweet","hair":"侧编发"},
 {"id":"summer","name":"夏海轻裙","file":"summer","kind":"outfit","season":"summer","style":"fresh","hair":"高双马尾"},
 {"id":"autumn","name":"秋枫针织装","file":"autumn","kind":"outfit","season":"autumn","style":"cozy","hair":"半扎丸子头"},
 {"id":"winter","name":"冬雪绒装","file":"winter","kind":"outfit","season":"winter","style":"cozy","hair":"双麻花辫"},
 {"id":"velvet","name":"月夜丝绒礼服","file":"velvet","kind":"outfit","season":"","style":"elegant","hair":"低侧马尾"},
 {"id":"noir","name":"黑金轻熟装","file":"noir","kind":"outfit","season":"autumn","style":"cool","hair":"齐肩短发"}]
const ACCESSORIES=[
 {"id":"snow_pin","name":"雪花发夹","slot":"head","index":0},
 {"id":"star_bow","name":"星蓝蝴蝶结","slot":"head","index":1},
 {"id":"sakura_pin","name":"樱花发饰","slot":"head","index":2},
 {"id":"moon_pin","name":"月牙发夹","slot":"head","index":3},
 {"id":"ice_crown","name":"冰晶小皇冠","slot":"head","index":4},
 {"id":"berry_pin","name":"莓果发夹","slot":"head","index":5},
 {"id":"leaf_crown","name":"林间花环","slot":"head","index":6},
 {"id":"blue_beret","name":"蓝羽贝雷帽","slot":"head","index":7},
 {"id":"blue_scarf","name":"冰蓝围巾","slot":"neck","index":8},
 {"id":"rose_scarf","name":"莓粉围巾","slot":"neck","index":9},
 {"id":"bell_brooch","name":"银铃胸针","slot":"brooch","index":10},
 {"id":"fur_collar","name":"软绒披肩","slot":"neck","index":11},
 {"id":"cherry_crown","name":"春樱花冠","slot":"head","index":0,"sheet":"season_accessories","fit":"crown"},
 {"id":"butterfly_clip","name":"青蝶发夹","slot":"head","index":1,"sheet":"season_accessories"},
 {"id":"straw_hat","name":"夏日草帽","slot":"head","index":2,"sheet":"season_accessories","fit":"hat"},
 {"id":"sunflower_clip","name":"向日葵发饰","slot":"head","index":3,"sheet":"season_accessories"},
 {"id":"maple_beret","name":"秋枫贝雷帽","slot":"head","index":4,"sheet":"season_accessories","fit":"hat"},
 {"id":"acorn_clip","name":"小橡果发夹","slot":"head","index":5,"sheet":"season_accessories"},
 {"id":"snow_earmuffs","name":"冬绒耳罩","slot":"head","index":6,"sheet":"season_accessories","fit":"earmuffs"},
 {"id":"festive_hat","name":"节日小红帽","slot":"head","index":7,"sheet":"season_accessories","fit":"hat"},
 {"id":"butterfly_brooch","name":"蝶影胸针","slot":"brooch","index":8,"sheet":"season_accessories"},
 {"id":"shell_necklace","name":"海贝项链","slot":"neck","index":9,"sheet":"season_accessories"},
 {"id":"amber_scarf","name":"暖枫围巾","slot":"neck","index":10,"sheet":"season_accessories"},
 {"id":"winter_bell","name":"冬绒铃铛领","slot":"neck","index":11,"sheet":"season_accessories"}]
static func all_items() -> Array: return OUTFITS+ACCESSORIES
static func item(id: String) -> Dictionary:
 for entry in all_items():
  if entry.id==id: return entry
 return {}
static func slot(id: String) -> String:
 var entry=item(id)
 return "outfit" if entry.get("kind","")=="outfit" else str(entry.get("slot",""))
static func name_of(id: String) -> String:
 if id=="": return "原装"
 return str(item(id).get("name",id))

static func season_for_month(month: int) -> String:
 if month in [3,4,5]: return "spring"
 if month in [6,7,8]: return "summer"
 if month in [9,10,11]: return "autumn"
 return "winter"
static func hair_of(id: String) -> String:
 return str(item(id).get("hair","原装长卷发"))
