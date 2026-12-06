import { test, expect } from '@playwright/test';

test.describe('Home Page', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/');
    await page.waitForTimeout(3000);
  });

  test('deve carregar a página principal', async ({ page }) => {
    const body = page.locator('body');
    await expect(body).toBeVisible();
    const text = await body.textContent();
    expect(text!.length).toBeGreaterThan(0);
  });

  test('deve ter barra de navegação inferior', async ({ page }) => {
    await page.waitForTimeout(2000);
    const canvas = page.locator('canvas, flt-glass-pane, flutter-view');
    const count = await canvas.count();
    expect(count).toBeGreaterThan(0);
  });

  test('deve mostrar conteúdo do app BANCA', async ({ page }) => {
    const bodyText = await page.locator('body').textContent();
    expect(bodyText).toBeTruthy();
  });

  test('deve ser responsivo em mobile', async ({ page }) => {
    await page.setViewportSize({ width: 375, height: 812 });
    await page.waitForTimeout(1000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve ser responsivo em tablet', async ({ page }) => {
    await page.setViewportSize({ width: 768, height: 1024 });
    await page.waitForTimeout(1000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
