// Keeps the files below /saved, where std/savedata.e puts them, in the browser's
// database. "neuc -web" adds this to a program that uses that library.
//
// It stores only files that this page changed, when they are closed. Emscripten's
// IDBFS makes the whole database like the files of the page instead: then two pages
// of one site, or two tabs, delete each other's files.
(Module["preRun"] ??= []).push(() => {
	const root = "/saved", below = path => path.startsWith(root + "/");
	let base;
	const fail = error => console.warn("Data is not saved in this browser: " + (error?.message ?? error));

	FS.mkdirTree(root);
	const change = work => {
		if (!base) return;
		try {
			const transaction = base.transaction("files", "readwrite");
			transaction.onabort = () => fail(transaction.error);
			work(transaction.objectStore("files"));
			transaction.commit?.(); // now, as the page may be about to close
		} catch (error) { fail(error); }
	};
	const put = (files, path) => {
		if (FS.isDir(FS.stat(path).mode)) {
			for (const name of FS.readdir(path)) if (name !== "." && name !== "..") put(files, path + "/" + name);
		} else files.put(FS.readFile(path), path);
	};
	const drop = (files, path) => {
		files.delete(path);
		files.delete(IDBKeyRange.bound(path + "/", path + "0", false, true)); // "0" comes after "/"
	};

	const watch = () => {
		const {close, unlink, rename} = FS;
		FS.close = stream => {
			const {path, flags, node} = stream;
			close.call(FS, stream);
			// (a file that was deleted while it was open has no name left)
			if (path && below(path) && (flags & 3) && FS.isFile(node.mode) && FS.analyzePath(path).object === node)
				change(files => put(files, path));
		};
		FS.unlink = path => {
			unlink.call(FS, path);
			if (below(path)) change(files => drop(files, path));
		};
		FS.rename = (from, to) => {
			rename.call(FS, from, to);
			if (below(from) || below(to)) change(files => {
				if (below(from)) drop(files, from);
				if (below(to)) { drop(files, to); put(files, to); }
			});
		};
	};

	// the program starts when the files are there, or when there is no database
	addRunDependency("saved");
	let waiting = true;
	const start = error => {
		if (!waiting) return;
		waiting = false;
		if (error) fail(error);
		watch();
		removeRunDependency("saved");
	};
	try {
		const request = indexedDB.open("neuphoria-saved", 1);
		request.onupgradeneeded = () => request.result.createObjectStore("files");
		request.onerror = () => start(request.error);
		request.onsuccess = () => {
			const files = request.result.transaction("files").objectStore("files").openCursor();
			files.onerror = () => start(files.error);
			files.onsuccess = () => {
				const cursor = files.result;
				if (!cursor) {
					if (waiting) base = request.result;
					return start();
				}
				if (waiting) {
					FS.mkdirTree(cursor.key.slice(0, cursor.key.lastIndexOf("/")));
					FS.writeFile(cursor.key, cursor.value);
				}
				cursor.continue();
			};
		};
		setTimeout(() => start("the database does not answer"), 5000);
	} catch (error) { start(error); }
});
