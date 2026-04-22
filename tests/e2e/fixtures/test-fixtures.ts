import { test as base, expect } from '@playwright/test';

/**
 * ForgeFlow Generated Test Fixtures
 */

// Extend base test with custom fixtures
export const test = base.extend<{
  authenticatedPage: Page;
}>({
  authenticatedPage: async ({ page }, use) => {
    // Setup: Login before test
    await page.goto('/login');
    await page.fill('input[name="email"]', process.env.TEST_USER_EMAIL || 'test@example.com');
    await page.fill('input[name="password"]', process.env.TEST_USER_PASSWORD || 'testpassword');
    await page.click('button[type="submit"]');
    
    // Wait for authentication to complete
    await page.waitForURL(/.*dashboard/);
    
    // Use the authenticated page
    await use(page);
    
    // Teardown: Logout after test
    await page.click('[data-testid="user-menu"]');
    await page.click('[data-testid="logout-button"]');
  },
});

export { expect };
