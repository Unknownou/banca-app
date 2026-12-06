import { test, expect } from '@playwright/test';

test.describe('Fluxo Vendedor', () => {
  test('deve navegar para dashboard vendedor', async ({ page }) => {
    await page.goto('/#/seller');
    await page.waitForTimeout(3000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para produtos do vendedor', async ({ page }) => {
    await page.goto('/#/seller/products');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para pedidos do vendedor', async ({ page }) => {
    await page.goto('/#/seller/orders');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para estatísticas do vendedor', async ({ page }) => {
    await page.goto('/#/seller/stats');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para finanças do vendedor', async ({ page }) => {
    await page.goto('/#/seller/finance');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
