const { defineConfig } = require("cypress");

module.exports = defineConfig({
  e2e: {
    baseUrl: "http://localhost:8000",
    video: true,
    screenshotOnRunFailure: true,
    supportFile: false,
  },
});
