import { chromium, FullConfig } from '@playwright/test';

/**
 * ForgeFlow Generated Global Setup
 * Runs once before all tests
 */
async function globalSetup(config: FullConfig) {
  console.log('🎭 Running global setup...');
  
  // Create browser for setup tasks
  const browser = await chromium.launch();
  const page = await browser.newPage();
  
  try {
    // Verify the application is running
    await page.goto(config.projects[0].use.baseURL || 'http://localhost:3000');
    console.log('✅ Application is running');
  } catch (error) {
    console.error('❌ Application is not running');
    throw error;
  } finally {
    await browser.close();
  }
}

export default globalSetup;
