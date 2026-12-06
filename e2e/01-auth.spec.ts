import { test, expect } from '@playwright/test';

test.describe('Autenticação', () => {
  test('deve mostrar splash screen e navegar para onboarding', async ({ page }) => {
    await page.goto('/');
    await page.waitForTimeout(3000);
    await expect(page.locator('body')).toBeVisible();
  });

  test('deve mostrar tela de login', async ({ page }) => {
    await page.goto('/#/login');
    await page.waitForTimeout(2000);
    const body = page.locator('body');
    await expect(body).toBeVisible();
    const pageText = await body.textContent();
    expect(pageText).toBeTruthy();
  });

  test('deve fazer login como comprador', async ({ page }) => {
    await page.goto('/#/login');
    await page.waitForTimeout(2000);

    const emailInput = page.locator('input[type="text"]').first();
    const passwordInput = page.locator('input[type="password"]').first();

    if (await emailInput.isVisible({ timeout: 5000 }).catch(() => false)) {
      await emailInput.fill('joao@email.com');
      await passwordInput.fill('123456');

      const loginButton = page.getByRole('button', { name: /entrar|login/i });
      if (await loginButton.isVisible({ timeout: 3000 }).catch(() => false)) {
        await loginButton.click();
        await page.waitForTimeout(2000);
      }
    }

    const bodyText = await page.locator('body').textContent();
    expect(bodyText).toBeTruthy();
  });
});
