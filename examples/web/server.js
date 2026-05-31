const http = require('http');
const os = require('os');

const server = http.createServer((req, res) => {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });

    const html = `
    <!DOCTYPE html>
    <html lang="ru">
    <head>
        <meta charset="UTF-8">
        <title>HestiaCP Node.js Test</title>
        <style>
            body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; margin: 40px; background-color: #f4f4f9; color: #333; }
            .container { background: white; padding: 30px; border-radius: 8px; box-shadow: 0 4px 6px rgba(0,0,0,0.1); max-width: 600px; margin: auto; }
            h1 { color: #2c3e50; font-size: 24px; }
            ul { list-style-type: none; padding: 0; }
            li { padding: 10px 0; border-bottom: 1px solid #eee; display: flex; justify-content: space-between; }
            strong { color: #2980b9; }
            .success { color: #27ae60; font-weight: bold; margin-bottom: 20px; display: inline-block; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🚀 Node.js + PM2 are working!</h1>
            <span class="success">Unix-socket successfully connected to NodeJS server!</span>
            
            <h2>System info:</h2>
            <ul>
                <li><strong>Hostname:</strong> <span>${os.hostname()}</span></li>
                <li><strong>OS:</strong> <span>${os.type()} ${os.release()}</span></li>
                <li><strong>Architecture:</strong> <span>${os.arch()}</span></li>
                <li><strong>Node.js version:</strong> <span>${process.version}</span></li>
                <li><strong>Free RAM:</strong> <span>${(os.freemem() / 1024 / 1024).toFixed(2)} MB of ${(os.totalmem() / 1024 / 1024).toFixed(2)} MB</span></li>
                <li><strong>Path (PWD):</strong> <span>${process.env.PWD || process.cwd()}</span></li>
            </ul>
        </div>
    </body>
    </html>
    `;
    
    res.end(html);
});

const PORT = process.env.PORT || 3000;

server.listen(PORT, () => {
    console.log(`Test app is running on: \${PORT}`);
});