// Renderiza as cinco categorias em PNG com fundo transparente.
// Mesma câmara e mesma luz para todas — a coerência vem daí, não da sorte.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const http = require('http');

const NOMES = [
  'moda', 'eletronicos', 'casa', 'beleza', 'outros',
  'alimentacao', 'desporto', 'livros', 'automoveis', 'servicos', 'computadores', 'brinquedos', 'saude', 'agricultura', 'construcao', 'animais', 'artesanato', 'acessorios',
];
const SAIDA = process.argv[2] || path.join(__dirname, 'saida');

/**
 * Um servidor minúsculo sobre esta pasta.
 *
 * Os módulos ES não carregam por `file://`: o Chromium bloqueia-os por CORS,
 * porque a origem é `null`. Servi-los por HTTP resolve, e é só local.
 */
function servir(pasta) {
  const tipos = { '.html': 'text/html', '.js': 'text/javascript' };
  const servidor = http.createServer((req, res) => {
    const rel = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '');
    const alvo = path.join(pasta, rel);
    // Não sair da pasta servida.
    if (!alvo.startsWith(pasta)) { res.writeHead(403).end(); return; }
    fs.readFile(alvo, (err, dados) => {
      if (err) { res.writeHead(404).end(); return; }
      res.writeHead(200, { 'Content-Type': tipos[path.extname(alvo)] || 'application/octet-stream' });
      res.end(dados);
    });
  });
  return new Promise((ok) => servidor.listen(0, '127.0.0.1', () => ok(servidor)));
}

(async () => {
  fs.mkdirSync(SAIDA, { recursive: true });

  const servidor = await servir(__dirname);
  const porta = servidor.address().port;

  const browser = await chromium.launch({
    args: ['--no-sandbox', '--use-gl=swiftshader', '--enable-unsafe-swiftshader'],
  });
  const page = await browser.newPage({ viewport: { width: 1200, height: 1200 } });

  const erros = [];
  page.on('pageerror', (e) => erros.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') erros.push(m.text()); });

  await page.goto(`http://127.0.0.1:${porta}/scene.html`);
  await page.waitForFunction(() => window.pronto === true, { timeout: 30000 });

  if (erros.length) {
    console.error('Erros na cena:', erros);
    process.exit(1);
  }


  for (const nome of NOMES) {
    const dataUrl = await page.evaluate((n) => window.desenhar(n), nome);
    const base64 = dataUrl.replace(/^data:image\/png;base64,/, '');
    const ficheiro = path.join(SAIDA, `${nome}.png`);
    fs.writeFileSync(ficheiro, Buffer.from(base64, 'base64'));
    const kb = (fs.statSync(ficheiro).size / 1024).toFixed(0);
    console.log(`  ${nome}.png  ${kb} KB`);
  }

  await browser.close();
  servidor.close();
  console.log('feito');
})().catch((e) => { console.error('FALHOU:', e.message); process.exit(1); });
