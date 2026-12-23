# Ilustrações 3D das categorias

Os cinco ícones em `assets/categories/` não são desenhados à mão: saem daqui,
de geometria three.js desenhada em WebGL no Chromium. A mesma câmara e a mesma
luz servem as cinco, e é isso que faz a fila parecer um conjunto.

```bash
cd tool/render_category_icons
npm install
npx playwright --version      # precisa de um Chromium com Playwright
node render.js saida          # 5 PNG de 1024×1024, fundo transparente
```

Depois reduz-se a 512×512 (o supersampling serve de anti-serrilhado) e copia-se
para `assets/categories/`, com o nome do `id` da categoria. O teste
`test/core/categories_assets_test.dart` falha se um ficheiro faltar ou sobrar.

Para acrescentar uma categoria: uma função nova em `scene.html`, o nome em
`NOMES` no `render.js`, e o id em `mock_categories.dart`.
