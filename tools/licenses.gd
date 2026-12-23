extends SceneTree
# Build the notices embedded in a redistributable Windows release directly
# from the installed engine's metadata and the font licenses in this repo.
func _init():
	var path="res://assets/notices.txt"
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:
		printerr("Cannot write ",path)
		quit(1)
		return
	f.store_line("PARALLAX PROTOCOL   /   THIRD-PARTY NOTICES\n")
	f.store_line("Godot Engine "+Engine.get_version_info().string+"\nhttps://godotengine.org/license/\n")
	f.store_line(Engine.get_license_text())
	f.store_line("\nCOMPONENTS USED BY GODOT ENGINE\n")
	for item in Engine.get_copyright_info():
		f.store_line("\n"+item.name)
		for entry in item.parts:
			f.store_line("  License: "+entry.license)
			for notice in entry.copyright:f.store_line("  "+notice)
	f.store_line("\nCOMPONENT LICENSE TEXTS\n")
	var licenses=Engine.get_license_info()
	for id in licenses:
		f.store_line("\n"+id+"\n")
		f.store_line(licenses[id])
	for font in ["BarlowCondensed","IBMPlexMono","Orbitron","SpaceGrotesk"]:
		f.store_line("\n"+font+"\n")
		f.store_line(FileAccess.get_file_as_string("res://assets/fonts/"+font+"-OFL.txt"))
	f.close()
	print("Third-party licenses written to ",path)
	quit()
