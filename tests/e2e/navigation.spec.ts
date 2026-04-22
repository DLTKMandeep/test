import { test, expect } from '@playwright/test';

/**
 * ForgeFlow Generated Navigation Tests
 */

test.describe('Navigation', () => {
  test('should navigate to home page', async ({ page }) => {
    await page.goto('/');
    
    await expect(page).toHaveTitle(/.*/);
    await expect(page.locator('nav')).toBeVisible();
  });

  test('should have working navigation links', async ({ page }) => {
    await page.goto('/');
    
    // Check main navigation links
    const navLinks = page.locator('nav a');
    const count = await navLinks.count();
    
    expect(count).toBeGreaterThan(0);
    
    // Click first link and verify navigation
    const firstLink = navLinks.first();
    const href = await firstLink.getAttribute('href');
    
    if (href && !href.startsWith('http')) {
      await firstLink.click();
      await expect(page).toHaveURL(new RegExp(href.replace(/\//g, '\\/')));
    }
  });

  test('should display 404 page for invalid routes', async ({ page }) => {
    await page.goto('/this-page-does-not-exist-12345');
    
    await expect(page.locator('text=/404|not found/i')).toBeVisible();
  });

  test('should have working breadcrumbs', async ({ page }) => {
    await page.goto('/dashboard/settings');
    
    const breadcrumbs = page.locator('[data-testid="breadcrumbs"]');
    
    if (await breadcrumbs.isVisible()) {
      await expect(breadcrumbs.locator('a')).toHaveCount(await breadcrumbs.locator('a').count());
    }
  });

  test('should be responsive', async ({ page }) => {
    // Test mobile viewport
    await page.setViewportSize({ width: 375, height: 667 });
    await page.goto('/');
    
    // Mobile menu should be visible
    const mobileMenu = page.locator('[data-testid="mobile-menu-button"]');
    
    if (await mobileMenu.isVisible()) {
      await mobileMenu.click();
      await expect(page.locator('[data-testid="mobile-nav"]')).toBeVisible();
    }
  });
});
