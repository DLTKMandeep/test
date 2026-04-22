import { test, expect } from '@playwright/test';

/**
 * ForgeFlow Generated Form Tests
 */

test.describe('Forms', () => {
  test.describe('Contact Form', () => {
    test('should display contact form', async ({ page }) => {
      await page.goto('/contact');
      
      await expect(page.locator('form')).toBeVisible();
      await expect(page.locator('input[name="name"]')).toBeVisible();
      await expect(page.locator('input[name="email"]')).toBeVisible();
      await expect(page.locator('textarea[name="message"]')).toBeVisible();
    });

    test('should validate required fields', async ({ page }) => {
      await page.goto('/contact');
      
      await page.click('button[type="submit"]');
      
      // Check for validation errors
      await expect(page.locator('[data-testid="error"]').first()).toBeVisible();
    });

    test('should validate email format', async ({ page }) => {
      await page.goto('/contact');
      
      await page.fill('input[name="email"]', 'invalid-email');
      await page.click('button[type="submit"]');
      
      await expect(page.locator('text=/invalid.*email/i')).toBeVisible();
    });

    test('should submit form successfully', async ({ page }) => {
      await page.goto('/contact');
      
      await page.fill('input[name="name"]', 'Test User');
      await page.fill('input[name="email"]', 'test@example.com');
      await page.fill('textarea[name="message"]', 'This is a test message');
      
      await page.click('button[type="submit"]');
      
      // Should show success message
      await expect(page.locator('text=/success|thank you/i')).toBeVisible();
    });
  });

  test.describe('Search Form', () => {
    test('should perform search', async ({ page }) => {
      await page.goto('/');
      
      const searchInput = page.locator('input[type="search"], input[name="search"], input[placeholder*="search" i]');
      
      if (await searchInput.isVisible()) {
        await searchInput.fill('test query');
        await searchInput.press('Enter');
        
        // Should navigate to search results or show results
        await expect(page.locator('text=/result|found|search/i')).toBeVisible();
      }
    });
  });
});
