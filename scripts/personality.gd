class_name PetPersonality
extends RefCounted
static var cache={}
static func json_file(name: String,fallback: Dictionary={}) -> Dictionary:
 if cache.has(name):return cache[name]
 if name not in ["character_traits.json","emotional_rules.json","behavior_preferences.json","food_preferences.json","interests.json","daily_habits.json","growth_rules.json"]:return fallback
 var path="res://personality/"+name
 var external=OS.get_executable_path().get_base_dir()+"/personality/"+name
 if FileAccess.file_exists(external):path=external
 var parser=JSON.new()
 if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:return fallback
 cache[name]=parser.data;return cache[name]
static func number(name: String,key: String,fallback: float,minimum: float,maximum: float) -> float:
 var value=json_file(name).get(key,fallback)
 if not (value is int or value is float) or not is_finite(float(value)):return fallback
 return clampf(float(value),minimum,maximum)
static func reset():cache.clear()
static func in_hours(hour: int,key: String,default_start: int,default_end: int) -> bool:
 var hours=json_file("daily_habits.json").get(key,[default_start,default_end])
 if not hours is Array or hours.size()!=2:return false
 var start=clampi(int(hours[0]),0,23);var end=clampi(int(hours[1]),0,23)
 return hour>=start and hour<=end if start<=end else hour>=start or hour<=end
