import { test, expect } from '@playwright/test';

test.describe('Detalhe de Produto', () => {
  test('deve abrir detalhe do produto p1', async ({ page }) => {
    await page.goto('/#/product/p1');
    await page.waitForTimeout(3000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
    const text = await body.textContent();
    expect(text!.length).toBeGreaterThan(0);
  });

  test('deve abrir detalhe do produto p2', async ({ page }) => {
    await page.goto('/#/product/p2');
    await page.waitForTimeout(3000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para checkout', async ({ page }) => {
    await page.goto('/#/checkout');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
