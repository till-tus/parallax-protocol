extends SceneTree
# Load as an external script with --main-pack pointing to a Windows build.
# The list of expected files comes from the source checkout. Every lookup
# below goes through the mounted release's res:// namespace.
var failures=[]
var counts={}
var expected=0
var length=0.

func require(condition,reason):
	if not condition:
		failures.append(reason)
		printerr("FAIL ",reason)

func inspect(relative):
	expected+=1
	var id="res://"+relative
	var extension=id.get_extension()
	if extension=="txt":
		var contents=FileAccess.get_file_as_string(id)
		if relative=="assets/notices.txt":
			var source=OS.get_cmdline_user_args()[0].path_join(relative)
			require(not contents.is_empty() and FileAccess.get_sha256(id)==FileAccess.get_sha256(source),"embedded third-party notices")
		else:
			require(contents.contains("SIL OPEN FONT LICENSE"),"font notice "+relative)
	else:
		require(ResourceLoader.exists(id),"absent "+relative)
		var resource=load(id)
		if not resource:
			require(false,"could not load "+relative)
			return
		match extension:
			"png","svg":
				require(resource is Texture2D and resource.get_width()>0 and resource.get_height()>0,"texture "+relative)
				var picture=resource.get_image()
				require(picture!=null and not picture.is_empty(),"decode "+relative)
			"wav","ogg":
				require(resource is AudioStream and resource.get_length()>0,"sound "+relative)
				length+=resource.get_length()
			"ttf":require(resource is Font and resource.has_char(65),"font "+relative)
			"gd":require(resource is Script,"script "+relative)
			"gdshader":require(resource is Shader,"shader "+relative)
			"gdshaderinc":require(resource is ShaderInclude,"shader library "+relative)
			"tscn":require(resource is PackedScene,"scene "+relative)
	counts[extension]=counts.get(extension,0)+1

func visit(base,relative):
	var here=base.path_join(relative)
	for file in DirAccess.get_files_at(here):
		if file.get_extension() in ["import","uid"]:continue
		inspect(relative.path_join(file))
	for directory in DirAccess.get_directories_at(here):
		visit(base,relative.path_join(directory))

func _init():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0].path_join("project.godot")):
		printerr("Please give the absolute source directory after --.")
		quit(1)
		return
	var project=ProjectSettings.get_setting("application/config/name")
	require(project=="Parallax Protocol","wrong mounted project")
	for directory in ["docs","tests","tools","dist",".work",".tools"]:
		require(not DirAccess.dir_exists_absolute("res://"+directory),"unexpected packaged directory "+directory)
	require(not OS.has_feature("editor") or FileAccess.file_exists("res://project.binary"),"embedded project not mounted")
	for directory in ["assets","game","world","ui"]:visit(args[0],directory)
	inspect("game.tscn")
	require(expected>310,"source file count")
	print("PACKAGE ",expected-failures.size(),"/",expected," resources, ",counts,"  ",snappedf(length,.1)," seconds of audio")
	quit(1 if not failures.is_empty() else 0)
