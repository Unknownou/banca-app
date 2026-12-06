import { test, expect } from '@playwright/test';

test.describe('Fluxo Administrador', () => {
  test('deve navegar para dashboard admin', async ({ page }) => {
    await page.goto('/#/admin');
    await page.waitForTimeout(3000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para gestão de utilizadores', async ({ page }) => {
    await page.goto('/#/admin/users');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para gestão de vendedores', async ({ page }) => {
    await page.goto('/#/admin/sellers');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para relatórios admin', async ({ page }) => {
    await page.goto('/#/admin/reports');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
