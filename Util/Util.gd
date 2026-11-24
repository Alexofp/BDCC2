extends Object
class_name Util

static func delete_children(node: Node):
	for n in node.get_children():
		node.remove_child(n)
		n.queue_free()

static func remove_all_signals(node: Node):
	var signals = node.get_signal_list()
	for cur_signal in signals:
		var conns = node.get_signal_connection_list(cur_signal.name)
		for cur_conn in conns:
			node.disconnect(cur_conn.signal, cur_conn.target)

static func remove_all_signals_with_target(node: Node, targetNode):
	var signals = node.get_signal_list()
	for cur_signal in signals:
		var conns = node.get_signal_connection_list(cur_signal.name)
		for cur_conn in conns:
			if(targetNode == cur_conn.target):
				node.disconnect(cur_conn.signal, cur_conn.target)

static func getAllMeshInstancesOfANode(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	
	var tocheck = [node]
	while(!tocheck.is_empty()):
		var thenode:Node = tocheck.pop_back()
		
		for n in thenode.get_children():
			if(n is MeshInstance3D):
				result.append(n)
			if(n.get_child_count() > 0):
				tocheck.append(n)
	
	return result

static func getFirstSkeleton3DOfANode(node: Node) -> Skeleton3D:
	var tocheck = [node]
	
	while(!tocheck.is_empty()):
		var thenode:Node = tocheck.pop_back()
		
		if(thenode is Skeleton3D):
			return thenode
		
		tocheck.append_array(thenode.get_children())
	
	return null

static func getScriptsInFolder(folder: String) -> Array[String]:
	return getResourcesFromFolder(folder, ["gd"])
	#var result = []
	#
	#var dir = DirAccess.open(folder)
	#if dir:
		#dir.list_dir_begin()
		#var file_name = dir.get_next()
		#while file_name != "":
			#if dir.current_is_dir():
				#pass
				##print("Found directory: " + file_name)
			#else:
				#if(file_name.get_extension() == "gd"):
					#var full_path = folder.path_join(file_name)
					#result.append(full_path)
			#file_name = dir.get_next()
	#else:
		#Log.Printerr("An error occurred when trying to access the path "+folder)
	#
	#return result

static func getScriptsInFolderSmart(folder: String, includeThisFolder = true, includeSubFolders = true, reqursive = true) -> Array:
	#return getFilesInFolderSmart(folder, ["gd"], includeThisFolder, includeSubFolders, reqursive)
	return getResourcesFromFolderSmart(folder, ["gd"], includeThisFolder, includeSubFolders, reqursive)

static func getFilesInFolderSmart(folder: String, extensions:Array[String], includeThisFolder = true, includeSubFolders = true, reqursive = true, _lowercaseExt:bool = true) -> Array[String]:
	var dir = DirAccess.open(folder)
	if(!dir):
		Log.Printerr("An error occurred when trying to access the path '"+folder+"'  Error="+error_string(DirAccess.get_open_error()))
		return []

	var result:Array[String] = []
	dir.include_navigational = false
	dir.list_dir_begin()
	var file_name:String = dir.get_next()
	while file_name != "":
		if dir.current_is_dir():
			if(includeSubFolders):
				var full_path:String = folder.path_join(file_name)
				result.append_array(getFilesInFolderSmart(full_path, extensions, true, reqursive))
			#print("Found directory: " + file_name)
		else:
			if(!includeThisFolder):
				file_name = dir.get_next()
				continue
			var theExt:String = file_name.get_extension()
			if(_lowercaseExt):
				theExt = theExt.to_lower()
			if(extensions.is_empty() || extensions.has(theExt)):
				var full_path:String = folder.path_join(file_name)
				result.append(full_path)
		file_name = dir.get_next()
	
	return result

static func sortFilePathsByModifiedData(_paths:Array[String], _newestFirst:bool = true):
	var _pathToModifiedTime:Dictionary[String, int]
	for thePath:String in _paths:
		_pathToModifiedTime[thePath] = FileAccess.get_modified_time(thePath)
	if(_newestFirst):
		_paths.sort_custom(func(a:String, b:String): return _pathToModifiedTime[a] > _pathToModifiedTime[b])
	else:
		_paths.sort_custom(func(a:String, b:String): return _pathToModifiedTime[a] < _pathToModifiedTime[b])

# Might need to be removed after getResources funcs were added
static func fix_resource_path(file:String) -> String:
	if file.ends_with(".remap"):
		file = file.trim_suffix(".remap")
	elif file.ends_with(".import"):
		file = file.trim_suffix(".import")
	return file

static func fix_resource_path_only_remap(file:String) -> String:
	if file.ends_with(".remap"):
		file = file.trim_suffix(".remap")
	return file

# Not needed anymore probably.
static func getFilesInFolderSmartFixPath(folder: String, ext: String, includeThisFolder = true, includeSubFolders = true, reqursive = true, getFullPath:bool = true) -> Array:
	var result:Array = []
	
	var dir = DirAccess.open(folder)
	if dir:
		dir.include_navigational = false
		dir.list_dir_begin()
		var file_name = fix_resource_path(dir.get_next())
		while file_name != "":
			if dir.current_is_dir():
				if(includeSubFolders):
					var full_path = folder.path_join(file_name)
					result.append_array(getFilesInFolderSmart(full_path, [ext], true, reqursive))
				#print("Found directory: " + file_name)
			else:
				if(!includeThisFolder):
					file_name = fix_resource_path(dir.get_next())
					continue
				if(file_name.get_extension() == ext):
					if(getFullPath):
						var full_path = folder.path_join(file_name)
						result.append(full_path)
					else:
						result.append(file_name)
			file_name = fix_resource_path(dir.get_next())
	else:
		printerr("An error occurred when trying to access the path "+folder)
	
	return result

static func moveValueUp(theArray:Array, theIndex:int):
	var thingie = theArray[theIndex]
	theArray.remove_at(theIndex)
	theIndex -= 1
	if(theIndex < 0):
		theIndex = 0
	theArray.insert(theIndex, thingie)

static func moveValueDown(theArray:Array, theIndex:int):
	var thingie = theArray[theIndex]
	theArray.remove_at(theIndex)
	theIndex += 1
	if(theIndex > theArray.size()):
		theIndex = theArray.size()
	theArray.insert(theIndex, thingie)

# https://godotengine.org/qa/20058/elegant-way-to-create-string-from-array-items
static func join(arr: Array, separator: String = "") -> String:
	var output = ""
	for s in arr:
		output += str(s) + separator
	output = output.left( output.length() - separator.length() )
	return output

#TODO: maybe switch name sanitizing to allowlist rather than blocklist. Only allow ASCII letter, numbers, some extra characters
static func sanitizeCharacterName(_theName:String) -> String:
	var result:String = ""
	
	_theName = _theName.strip_escapes()
	
	for letter in _theName:
		if(letter in ["\n", "\r", "\t", "[", "]", "(", ")", "{", "}", "=", "$", "#", "@", "\\", "/", "<", ">"]):
			continue
		result += letter
	
	return result

static func sanitizeFileName(_theName:String, _replaceSpaces:bool = true) -> String:
	_theName = _theName.strip_escapes()
	_theName = _theName.validate_filename()
	if(_replaceSpaces):
		_theName = _theName.replace(" ", "_")
	return _theName

static func fileExists(_path:String) -> bool:
	return FileAccess.file_exists(_path)

static func addPostfixToFilename(_filename:String, _postfix:String) -> String:
	var theExt:String = _filename.get_extension()
	return _filename.get_basename()+_postfix+(("."+theExt) if !theExt.is_empty() else "")

static func constructFilepathFromDirNameExt(_dir:String, _filename:String, _ext:String) -> String:
	var _res:String = _dir.path_join(_filename)
	if(!_ext.is_empty()):
		_res += "."+_ext
	return _res

static func findUniqueFilepath(_filename:String, _postfix:String = "_", _replaceSpaces:bool = true) -> String:
	var theBase:String = _filename.get_base_dir()
	var theFilenameNoExt:String = _filename.get_file().get_basename()
	var theExtension:String = _filename.get_extension()
	
	theFilenameNoExt = sanitizeFileName(theFilenameNoExt, _replaceSpaces)
	theExtension = sanitizeFileName(theExtension, _replaceSpaces)
	
	var _testPath:String = constructFilepathFromDirNameExt(theBase, theFilenameNoExt, theExtension)
	if(!FileAccess.file_exists(_testPath)):
		return _testPath
	var _i:int = 2
	while(FileAccess.file_exists( constructFilepathFromDirNameExt(theBase, theFilenameNoExt+_postfix+str(_i), theExtension) )):
		_i += 1
	return constructFilepathFromDirNameExt(theBase, theFilenameNoExt+_postfix+str(_i), theExtension)

static func folderExists(path:String) -> bool:
	#var dir = DirAccess.open(path)
	#if(dir):
	#	return true
	if(DirAccess.dir_exists_absolute(path)):
		return true
	return false

static func createFolder(_path:String):
	DirAccess.make_dir_recursive_absolute(_path)

## Returned path is local to the folder. Technically faster than getResourcesFromFolder() but you need to join it with the folder yourself
static func getResourcesFromFolderLocalPath(_folder:String, _extentions:Array[String]) -> Array[String]:
	var result:Array[String] = []
	var resourceList := ResourceLoader.list_directory(_folder)
	for resourcePath in resourceList:
		var extension := resourcePath.get_extension()
		# For editor builds
		if (extension in _extentions):
			result.append(resourcePath)
	return result

static func getResourcesFromFolder(_folder:String, _extentions:Array[String]) -> Array[String]:
	var result:Array[String] = []
	var resourceList := ResourceLoader.list_directory(_folder)
	for resourcePath in resourceList:
		var extension := resourcePath.get_extension()
		# For editor builds
		if (extension in _extentions):
			result.append(_folder.path_join(resourcePath))
	return result

static func getResourcesFromFolderRecursiveLocalPath(_folder:String, _extentions:Array[String]) -> Array[String]:
	var result:Array[String] = []
	var resourceList := ResourceLoader.list_directory(_folder)
	for resourcePath in resourceList:
		if(resourcePath.ends_with("/")):
			var extraPaths := getResourcesFromFolderRecursiveLocalPath(_folder.path_join(resourcePath), _extentions)
			for extraPath in extraPaths:
				result.append(resourcePath.path_join(extraPath))
		else:
			var extension := resourcePath.get_extension()
			# For editor builds
			if (extension in _extentions):
				result.append(resourcePath)
	return result

static func getResourcesFromFolderRecursive(_folder:String, _extentions:Array[String]) -> Array[String]:
	var result:Array[String] = []
	var resourceList := ResourceLoader.list_directory(_folder)
	for resourcePath in resourceList:
		if(resourcePath.ends_with("/")):
			var extraPaths := getResourcesFromFolderRecursiveLocalPath(_folder.path_join(resourcePath), _extentions)
			for extraPath in extraPaths:
				result.append(_folder.path_join(resourcePath.path_join(extraPath)))
		else:
			var extension := resourcePath.get_extension()
			# For editor builds
			if (extension in _extentions):
				result.append(_folder.path_join(resourcePath))
	return result

static func getResourcesFromFolderSmart(_folder:String, _extentions:Array[String], includeThisFolder:bool = true, includeSubFolders:bool = true, reqursive:bool = true, fullPath:bool = true) -> Array[String]:
	var result:Array[String] = []
	var resourceList := ResourceLoader.list_directory(_folder)
	for resourcePath in resourceList:
		if(resourcePath.ends_with("/")):
			if(includeSubFolders):
				var extraPaths := getResourcesFromFolderSmart(_folder.path_join(resourcePath), _extentions, true, reqursive, reqursive, fullPath)
				for extraPath in extraPaths:
					result.append(extraPath if fullPath else resourcePath.path_join(extraPath))
		elif(includeThisFolder):
			var extension := resourcePath.get_extension()
			# For editor builds
			if (extension in _extentions):
				result.append(_folder.path_join(resourcePath) if fullPath else resourcePath)
	return result

# Input: 127.0.0.1:12345
# output: ["127.0.0.1", 12345]
# Input: 127.0.0.1
# output: ["127.0.0.1"]
# Input: 127.0.0.1:12345:6969
# output: ["127.0.0.1", 12345]
static func separateIPPort(address:String) -> Array:
	if address.contains(":"):
		var parts:Array = address.split(":")
		var host:String = parts[0]
		var port:int = (parts[1] as String).to_int()
		return [host, port]
	else:
		return [address]

## input splitOnFirst("Test.Meow.Woof", ".")
## output ["Test", "Meow.Woof"]
## Might either return a one element array or a 2 element array
static func splitOnFirst(theText: String, sep: String) -> Array[String]:
	if sep.is_empty():
		return [theText]

	var idx := theText.find(sep)
	if idx == -1:
		return [theText]

	var before := theText.substr(0, idx)
	var after := theText.substr(idx + sep.length(), theText.length() - (idx + sep.length()))
	return [before, after]

# Always return sa 2-element array
static func splitOnFirstOLD(text: String, separator: String) -> Array[String]:
	var stuff:PackedStringArray = text.split(separator)
	
	if(stuff.is_empty()):
		return ["", ""]
	if(stuff.size() <= 1):
		return [stuff[0], ""]
	
	var firstEntry:String = stuff[0]
	stuff.remove_at(0)
	
	return [firstEntry, join(stuff, separator)]

## Rounds a float number up to the specified amount of digits after the dot
## round(123.456, 1) returns 123.5
static func roundF(number: float, digitsAmount: int = 0) -> float:
	var mult:float = 1.0
	for _i in range(digitsAmount):
		mult *= 10.0
	
	return round(number*mult)/mult

static func setBit(mask: int, bit: int, on: bool) -> int:
	if bit < 0:
		push_error("set_bit: bit index must be >= 0")
		return mask
	var bitmask: int = 1 << bit
	if on:
		return mask | bitmask
	else:
		# & ~bitmask clears that bit
		return mask & ~bitmask

static func setBitOn(mask: int, bit: int) -> int:
	if bit < 0:
		push_error("set_bit: bit index must be >= 0")
		return mask
	var bitmask: int = 1 << bit
	return mask | bitmask

static func setBitOff(mask: int, bit: int) -> int:
	if bit < 0:
		push_error("set_bit: bit index must be >= 0")
		return mask
	var bitmask: int = 1 << bit
	return mask & ~bitmask

static func getBit(mask: int, bit: int) -> bool:
	if bit < 0:
		push_error("get_bit: bit index must be >= 0")
		return false
	return (mask & (1 << bit)) != 0

#static func countBits(mask: int) -> int:
	#var x: int = mask
	## Normalize negative values to their 64-bit two's-complement representation
	## so counting works predictably. Adjust mask width if needed.
	#if x < 0:
		#x = mask & 0xFFFFFFFFFFFFFFFF
	#var count: int = 0
	#while x != 0:
		#x &= x - 1
		#count += 1
	#return count

# Moves the value away from 0
# unclampValue(0.02, 0.2) = 0.2
# unclampValue(-0.01, 0.3) = -0.3
# unclampValue(0.0, 0.1) = 0.1 (zero treated as possitive)
static func unclampValue(_val:float, _minValue:float) -> float:
	if(_val >= 0.0 && _val < _minValue):
		return _minValue
	if(_val < 0.0 && _val > -_minValue):
		return -_minValue
	return _val

# Util.getNextInArray(["one", "two", "three"], "one") -> returns "two"
# Util.getNextInArray(["one", "two", "three"], "two") -> returns "three"
# Util.getNextInArray(["one", "two", "three"], "three") -> returns "one"
static func getNextInArray(_ar:Array, _val:Variant) -> Variant:
	if(_ar.is_empty()):
		return _val
	
	var _indx:int = _ar.find(_val)
	var _arAm:int = _ar.size()
	
	_indx += 1
	if(_indx < 0 || _indx >= _arAm):
		_indx = 0
	
	return _ar[_indx]

static func readFile(_path:String) -> String:
	var file := FileAccess.open(_path, FileAccess.READ)
	if(!file):
		Log.Printerr("Failed to read file: "+_path)
		return ""
	return file.get_as_text()

static func moveValueTo(_val:float, _target:float, _speed:float) -> float:
	if(_val < _target):
		_val += _speed
		if(_val > _target):
			_val = _target
	elif(_val > _target):
		_val -= _speed
		if(_val < _target):
			_val = _target
	return _val

# input ["a", "b", "c"]
# output "a, b and c"
static func humanReadableList(arr: Array[String], andConnector: String = "and", commaConnector: String = ",") -> String:
	var arrSize := arr.size()
	if(arrSize == 0):
		return ""
	if(arrSize == 1):
		return arr[0]
	if(arrSize == 2):
		return arr[0] + " "+andConnector+" " + arr[1]
	
	var res := ""
	for i in arrSize:
		if(i == (arrSize - 1)):
			res += " "+andConnector+" "
		
		res += arr[i]
		
		if(i <= (arrSize - 3)):
			res += commaConnector + " "
	return res

# Example return 6h32m22s
static func getTimeStringShort(_seconds:int) -> String:
	var _isNegative:bool = _seconds < 0
	var total:int = absi(_seconds)
	
	@warning_ignore("integer_division")
	var hours:int = total / 3600
	@warning_ignore("integer_division")
	var minutes:int = (total % 3600) / 60
	var seconds:int = total % 60
	
	var result:String = ""
	if(hours > 0):
		result += "%dh" % hours
	if(hours > 0 || minutes > 0):
		result += "%dm" % minutes
	result += "%ds" % seconds
	
	return ("-" if _isNegative else "") + result

static func getTimeStringShortF(_seconds:float) -> String:
	return getTimeStringShort(int(roundf(_seconds)))

static func getBuffsTexts(theBuffs:Array[Buff]) -> Array[String]:
	if(theBuffs.is_empty()):
		return []
	var result:Array[String]
	for theBuff in theBuffs:
		if(theBuff.invisible):
			continue
		result.append("[color=#"+theBuff.getColor().to_html(false)+"]"+theBuff.getName()+" "+theBuff.getBuffText()+"[/color]")
	return result

static var ray_cast_query := PhysicsRayQueryParameters3D.new()
static var ray_cast_result := PhysicsIntersectRayResult3D.new()
static var ray_cast_space:PhysicsDirectSpaceState3D

## returns dictionary containing "position", "normal", "collider", "shape"
## returns empty dictionary if nothing hit.
static func castRaySlow(_node:Node, start : Vector3, end : Vector3, mask : int = 0x7FFFFFFF, ignore_objects := [], collide_with_areas := false, hit_from_inside := false) -> Dictionary:
	var global_world : World3D = _node.get_world_3d()
	var space_state := global_world.direct_space_state
	if(!ray_cast_query):
		ray_cast_query = PhysicsRayQueryParameters3D.new()
	ray_cast_query.collide_with_areas = collide_with_areas
	ray_cast_query.hit_from_inside = hit_from_inside
	ray_cast_query.from = start
	ray_cast_query.to = end
	ray_cast_query.exclude = ignore_objects
	ray_cast_query.collision_mask = mask
	return space_state.intersect_ray(ray_cast_query)

static func castRay(start : Vector3, end : Vector3, mask : int = 0x7FFFFFFF, ignore_objects:Array[RID]= [], collide_with_areas := false, hit_from_inside := false) -> PhysicsIntersectRayResult3D:
	ray_cast_query.collide_with_areas = collide_with_areas
	ray_cast_query.hit_from_inside = hit_from_inside
	ray_cast_query.from = start
	ray_cast_query.to = end
	ray_cast_query.exclude = ignore_objects
	ray_cast_query.collision_mask = mask
	if(!ray_cast_space && DummyNode3D):
		ray_cast_space = DummyNode3D.get_world_3d().direct_space_state
	if(!ray_cast_space.intersect_ray_into(ray_cast_query, ray_cast_result)):
		return null
	return ray_cast_result

static func fuzzySearchResultToStringArray(_ar:Array[FuzzySearchMatch]) -> Array[String]:
	var _res:Array[String]
	for _en:FuzzySearchMatch in _ar:
		_res.append(_en.target)
	return _res

static func fuzzySearchResultToIndexArray(_ar:Array[FuzzySearchMatch]) -> Array[int]:
	var _res:Array[int]
	for _en:FuzzySearchMatch in _ar:
		_res.append(_en.original_index)
	return _res

static func getIPAndPort(_str:String, _defaultPort:int = 12345, _defaultIP:String = "127.0.0.1") -> Array:
	var theSplit:Array = _str.split(":", false, 1)
	if(theSplit.is_empty()):
		return [_defaultIP, _defaultPort]
	if(theSplit.size() == 1):
		return [theSplit[0], _defaultPort]
	return [theSplit[0], int(theSplit[1])]

static func getGlobalTimeSeconds() -> int:
	return int(Time.get_unix_time_from_system())

# Math, I dunno.
# Takes an amount of items and the chance to steal a single item, returns the amount that got stolen.
# Should be faster than doing a loop.
static func rollStealAmount(_amount: int, _chance: float) -> int:
	if(_chance <= 0.0 || _amount <= 0):
		return 0
	if(_chance >= 1.0):
		return _amount
	if(_amount == 1): # The fastest path if there is only 1 item
		return randf() <= _chance
	
	var mean:float = _amount * _chance
	if(mean >= 10.0): # Fast path, accurate enough maybe
		var std:float = sqrt(mean * (1.0 - _chance))
		return clampi(roundi(randfn(mean, std)), 0, _amount)
	
	var stolen:int = 0
	var trials:int = 0
	var log_q:float = log(1.0 - _chance)
	while true:
		trials += floori(log(randf()) / log_q) + 1
		if trials > _amount:
			return stolen
		stolen += 1
	return stolen
