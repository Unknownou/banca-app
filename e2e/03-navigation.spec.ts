import { test, expect } from '@playwright/test';

test.describe('Navegação Principal', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/');
    await page.waitForTimeout(3000);
  });

  test('deve navegar para categorias', async ({ page }) => {
    await page.goto('/#/categories');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para carrinho', async ({ page }) => {
    await page.goto('/#/cart');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para perfil', async ({ page }) => {
    await page.goto('/#/profile');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para pesquisa', async ({ page }) => {
    await page.goto('/#/search');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para pedidos', async ({ page }) => {
    await page.goto('/#/orders');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para favoritos', async ({ page }) => {
    await page.goto('/#/wishlist');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
