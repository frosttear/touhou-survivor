const overlay = document.getElementById('status');
const progress = document.getElementById('status-progress');
const note = document.getElementById('status-notice');
overlay.style.visibility = 'visible';
progress.style.display = 'block';
note.style.cssText = 'display:block;position:absolute;bottom:15%;background:#12152bdd;padding:8px 16px';
note.textContent = '准备启动…';

async function enableCache() {
    if (!('serviceWorker' in navigator)) return;
    try {
        await navigator.serviceWorker.register('./sw.js', {updateViaCache: 'none'});
        if (!navigator.serviceWorker.controller) {
            await new Promise(resolve => {
                navigator.serviceWorker.addEventListener('controllerchange', resolve, {once:true});
                if (navigator.serviceWorker.controller) resolve();
            });
        }
    } catch (err) {
        console.warn('Offline cache unavailable', err);
    }
}

async function loadPack(stage, update = () => {}) {
    const files = release.packs[stage];
    const total = files.reduce((sum, [,size]) => sum + size, 0);
    let loaded = 0;
    const pieces = await Promise.all(files.map(async ([url, size]) => {
        const response = await fetch(url);
        if (!response.ok) throw Error(url);
        const chunk = await response.blob();
        if (chunk.size !== size) throw Error('Incomplete file: ' + url);
        loaded += size;
        update(loaded / total);
        return chunk;
    }));
    return new Blob(pieces).arrayBuffer();
}

async function boot() {
    // Cache access is optional. A blocked worker must not prevent online play.
    await Promise.race([enableCache(), new Promise(resolve => setTimeout(resolve, 2500))]);
    const base = release.config.executable;
    await new Promise((resolve, reject) => {
        const script = document.createElement('script');
        script.src = base + '.js';
        script.onload = resolve;
        script.onerror = () => reject(Error(script.src));
        document.head.appendChild(script);
    });
    const missing = Engine.getMissingFeatures({threads:false});
    if (missing.length) throw Error(missing.join(', '));
    const state = {};
    window.stagePacks = {
        request(stage) {
            if (!release.packs[stage] || state[stage]) return;
            state[stage] = 'loading';
            loadPack(stage).then(bytes => {
                game.copyToFS('/tmp/' + stage + '.pck', bytes);
                state[stage] = 'ready';
            }).catch(err => {
                console.warn('Background load failed', err);
                state[stage] = 'failed';
            });
        },
        status(stage) { return state[stage] || 'idle'; },
        retry(stage) { delete state[stage]; this.request(stage); }
    };
    note.textContent = '加载引擎与雾之湖…';
    let wasm = 0, core = 0;
    function showProgress() {
        progress.value = (wasm + core) / 2;
        if (core === 1 && wasm === 1) note.textContent = '正在启动游戏…';
    }
    release.config.onProgress = (current, total) => {
        if (total) wasm = Math.min(1, current / total);
        showProgress();
    };
    const game = new Engine(release.config);
    const [, pack] = await Promise.all([
        game.init(base), loadPack('core', fraction => {core = fraction; showProgress();})
    ]);
    note.textContent = '正在启动游戏…';
    await game.preloadFile(pack, 'index.pck');
    await game.start({args:['--main-pack', 'index.pck']});
    overlay.remove();
    navigator.serviceWorker?.controller?.postMessage({
        type:'started', revision:release.revision,
        required:release.extras.concat(release.packs.core.map(([url]) => url)),
        keep:Object.values(release.packs).flat().map(([url]) => url)
    });
}

boot().catch(err => {
    console.error(err);
    note.textContent = '加载失败，请检查网络。点击重试';
    note.style.cursor = 'pointer';
    note.onclick = () => location.reload();
});
