module.exports = {
  apps: [{
    name: 'messenger-backend',
    script: './src/server.js',
    env: {
      NODE_ENV: 'production',
    }
  }]
};