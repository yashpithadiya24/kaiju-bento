class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH: String = "user://save.json"


static func save_session(session: CampaignSession, path: String = DEFAULT_SAVE_PATH) -> bool:
	if session == null or path.is_empty():
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(session.to_dict(), "\t"))
	file.flush()
	file.close()
	return true


static func load_session(session: CampaignSession, path: String = DEFAULT_SAVE_PATH) -> bool:
	if session == null or path.is_empty() or not FileAccess.file_exists(path):
		return false
	var raw: String = FileAccess.get_file_as_string(path)
	if raw.strip_edges().is_empty():
		return false
	var json: JSON = JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		return false
	session.from_dict(json.data as Dictionary)
	return true


static func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if path.is_empty() or not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
