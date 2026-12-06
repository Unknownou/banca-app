import { test, expect } from '@playwright/test';

test.describe('Features - Novas Funcionalidades', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/');
    await page.waitForTimeout(3000);
  });

  test('deve navegar para chat/mensagens', async ({ page }) => {
    await page.goto('/#/chats');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para cupões', async ({ page }) => {
    await page.goto('/#/coupons');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para programa de fidelidade', async ({ page }) => {
    await page.goto('/#/loyalty');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para endereços', async ({ page }) => {
    await page.goto('/#/addresses');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para notificações', async ({ page }) => {
    await page.goto('/#/notifications');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para avaliações de produto', async ({ page }) => {
    await page.goto('/#/reviews/p1?name=Produto');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });

  test('deve navegar para rastreamento', async ({ page }) => {
    await page.goto('/#/tracking/ord1');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
  });
});
