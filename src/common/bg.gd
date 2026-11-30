class_name Bg
extends RefCounted
## M003: background work for scene builds. run() hands a callable to the
## WorkerThreadPool and waits for it frame by frame, so the main thread keeps
## drawing (the loading screen animates) while voxels are generated and
## meshed. The callable must not touch nodes inside the active scene tree;
## building nodes that are not in the tree yet is fine.
##   await Bg.run(get_tree(), func() -> void: heavy_work())


static func run(tree: SceneTree, c: Callable) -> void:
	var id := WorkerThreadPool.add_task(c, true)
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
