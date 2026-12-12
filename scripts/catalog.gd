class_name PetCatalog
extends RefCounted
const OUTFITS=[
 {"id":"mint","name":"薄荷雏菊茶裙","file":"mint","kind":"outfit","season":"spring","style":"fresh","hair":"雏菊缎带卷发"},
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
const HIDDEN_OUTFITS=[
 {"id":"secret_fengguan","name":"凤冠霞帔","kind":"outfit","style":"elegant"},
 {"id":"secret_moonlaurel","name":"月桂霜华","kind":"outfit","style":"elegant"}]
# Accessories are authored into the outfit art, never composited over a pose.
const ACCESSORIES=[
 {"id":"crystal_detail","name":"冰晶发饰","outfit":"spring","outfits":["spring"],"description":"清透的小冰晶，与发辫和耳侧线条融为一体。"},
 {"id":"scarf_detail","name":"冰蓝围巾","outfit":"winter","outfits":["winter"],"description":"柔软的冰蓝围巾，随衣领和姿势一起变化。"},
 {"id":"star_detail","name":"星辉胸针","outfit":"sailor","outfits":["sailor"],"description":"小巧的银蓝星形胸针，直接别在服装原画上。"}]
static func all_items() -> Array:return OUTFITS+HIDDEN_OUTFITS
static func detail(id: String) -> Dictionary:
 for entry in ACCESSORIES:
  if entry.id==id:return entry
 return {}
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
