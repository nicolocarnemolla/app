extends Node
## Autoload "Pools": object pooling per proiettili ed effetti.
## I nodi riutilizzabili vivono qui (fuori dalla scena della stanza) e vengono disattivati invece che distrutti.
## Un nodo in pool può implementare `on_pool_acquire()` e `on_pool_release()`.

## Nodi liberi per scena (chiave: percorso della scena).
var _free: Dictionary[String, PoolList] = {}
var _active: Dictionary[Node, bool] = {}


func acquire(scene: PackedScene) -> Node:
	var key: String = scene.resource_path
	var list: Array[Node] = _list_for(key)
	var node: Node
	if list.is_empty():
		node = scene.instantiate()
		node.set_meta(&"pool_key", key)
		add_child(node)
	else:
		node = list.pop_back()
		node.process_mode = Node.PROCESS_MODE_INHERIT
	if node is CanvasItem:
		(node as CanvasItem).show()
	_active[node] = true
	if node.has_method(&"on_pool_acquire"):
		node.call(&"on_pool_acquire")
	return node


## Restituisce un nodo al pool. Sicuro da chiamare durante le callback di fisica.
func release(node: Node) -> void:
	if not _active.has(node):
		return
	_active.erase(node)
	_release_now.call_deferred(node)


func release_all() -> void:
	var nodes: Array[Node] = _active.keys()
	for node: Node in nodes:
		release(node)


func active_count() -> int:
	return _active.size()


func _release_now(node: Node) -> void:
	if not is_instance_valid(node) or _active.has(node):
		return
	if node.has_method(&"on_pool_release"):
		node.call(&"on_pool_release")
	if node is CanvasItem:
		(node as CanvasItem).hide()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	var key: String = str(node.get_meta(&"pool_key", ""))
	_list_for(key).append(node)


func _list_for(key: String) -> Array[Node]:
	if not _free.has(key):
		_free[key] = PoolList.new()
	return _free[key].nodes


class PoolList:
	var nodes: Array[Node] = []
