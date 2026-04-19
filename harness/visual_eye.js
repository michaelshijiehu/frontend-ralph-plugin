const puppeteer = require('puppeteer');
const fs = require('fs');
const { PNG } = require('pngjs');
const pixelmatch = require('pixelmatch');

const getArg = (flag) => {
    const idx = process.argv.indexOf(flag);
    return (idx !== -1 && process.argv[idx + 1]) ? process.argv[idx + 1] : null;
};

const devUrl = getArg('--url') || 'http://localhost:3000';
const targetImg = getArg('--target');

// 核心增强：解决尺寸不一致的比较逻辑 (Padding to Max)
async function compareImages(targetPath, screenshotPath, diffPath) {
    if (!fs.existsSync(targetPath) || !fs.existsSync(screenshotPath)) return 0;
    
    let target = PNG.sync.read(fs.readFileSync(targetPath));
    let screen = PNG.sync.read(fs.readFileSync(screenshotPath));
    
    const width = Math.max(target.width, screen.width);
    const height = Math.max(target.height, screen.height);
    
    // 修正：逐行拷贝 (Row-by-row copy) 以处理 Stride 变化
    function pad(img, w, h) {
        if (img.width === w && img.height === h) return img;
        const newImg = new PNG({ width: w, height: h, fill: true });
        
        // 每一行的字节数 (RGBA = 4 bytes per pixel)
        const rowLen = img.width * 4;
        for (let y = 0; y < img.height; y++) {
            const sourceOffset = y * img.width * 4;
            const targetOffset = y * w * 4;
            img.data.copy(newImg.data, targetOffset, sourceOffset, sourceOffset + rowLen);
        }
        return newImg;
    }
    
    const paddedTarget = pad(target, width, height);
    const paddedScreen = pad(screen, width, height);
    const diff = new PNG({ width, height });
    
    const numDiffPixels = pixelmatch(
        paddedTarget.data, 
        paddedScreen.data, 
        diff.data, 
        width, 
        height, 
        { threshold: 0.1 }
    );
    
    fs.writeFileSync(diffPath, PNG.sync.write(diff));
    const totalPixels = width * height;
    return ((1 - numDiffPixels / totalPixels) * 100).toFixed(2);
}

(async () => {
    console.log(`📡 [Visual Eye] 正在扫描: ${devUrl}`);
    const browser = await puppeteer.launch();
    const page = await browser.newPage();
    await page.setViewport({ width: 1280, height: 800 });
    
    try {
        await page.goto(devUrl, { waitUntil: 'networkidle2', timeout: 8000 });
        await page.screenshot({ path: 'ralph_current_ui.png' });
        
        let score = null;
        if (targetImg) {
            console.log(`📏 [Audit] 正在比对目标设计图: ${targetImg}`);
            score = await compareImages(targetImg, 'ralph_current_ui.png', 'ralph_diff.png');
        }
        
        // 关键元素元数据提取
        const uiReport = await page.evaluate(() => {
            return Array.from(document.querySelectorAll('button, h1, h2, nav, [class*="card"]')).map(el => {
                const rect = el.getBoundingClientRect();
                return { tag: el.tagName, text: el.innerText.substring(0, 15), x: rect.x, y: rect.y };
            });
        });

        fs.writeFileSync('visual_report.json', JSON.stringify({
            timestamp: new Date().toISOString(),
            visual_score: score,
            elements: uiReport
        }, null, 2));
        
        await browser.close();
        console.log(`✅ [Success] 相似度得分: ${score}%`);
    } catch (e) {
        console.error(`❌ [Error] 视觉审计失败: ${e.message}`);
        process.exit(1);
    }
})();
