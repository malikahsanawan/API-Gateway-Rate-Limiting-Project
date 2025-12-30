const express = require('express');
const jwt = require('jsonwebtoken');
const cors = require('cors');
const bcrypt = require('bcryptjs');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'your-super-secret-jwt-key-change-in-production';
const CLIENT_ID = process.env.CLIENT_ID || 'demo-client';
const CLIENT_SECRET = process.env.CLIENT_SECRET || 'demo-secret';

// Middleware
app.use(cors());
app.use(express.json());

// In-memory user store (in production, use a database)
let users = [];

// Initialize users with hashed password on startup
async function initializeUsers() {
  const hashedPassword = await bcrypt.hash('demo123', 10);
  users = [
    {
      id: '1',
      username: 'demo',
      password: hashedPassword,
      email: 'demo@example.com'
    }
  ];
  console.log('Users initialized');
}

// Initialize on startup
initializeUsers();

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'ok', service: 'auth-service' });
});

// OAuth2 Token Endpoint
app.post('/auth/token', async (req, res) => {
  const { grant_type, client_id, client_secret, username, password, scope } = req.body;

  // Validate client credentials
  if (client_id !== CLIENT_ID || client_secret !== CLIENT_SECRET) {
    return res.status(401).json({
      error: 'invalid_client',
      error_description: 'Invalid client credentials'
    });
  }

  // Handle password grant type
  if (grant_type === 'password') {
    // Find user
    const user = users.find(u => u.username === username);
    
    if (!user) {
      return res.status(401).json({
        error: 'invalid_grant',
        error_description: 'Invalid username or password'
      });
    }

    // Verify password using bcrypt
    try {
      const passwordValid = await bcrypt.compare(password, user.password);
      
      if (!passwordValid) {
        return res.status(401).json({
          error: 'invalid_grant',
          error_description: 'Invalid username or password'
        });
      }

      // Generate JWT token
      const token = jwt.sign(
        {
          sub: user.id,
          username: user.username,
          email: user.email,
          scope: scope || 'read write'
        },
        JWT_SECRET,
        { expiresIn: '1h' }
      );

      return res.json({
        access_token: token,
        token_type: 'Bearer',
        expires_in: 3600,
        scope: scope || 'read write'
      });
    } catch (error) {
      return res.status(500).json({
        error: 'server_error',
        error_description: 'Internal server error'
      });
    }
  }

  // Handle client credentials grant type
  if (grant_type === 'client_credentials') {
    const token = jwt.sign(
      {
        client_id: client_id,
        scope: scope || 'read write'
      },
      JWT_SECRET,
      { expiresIn: '1h' }
    );

    return res.json({
      access_token: token,
      token_type: 'Bearer',
      expires_in: 3600,
      scope: scope || 'read write'
    });
  }

  res.status(400).json({
    error: 'unsupported_grant_type',
    error_description: 'Grant type not supported'
  });
});

// Token validation endpoint
app.post('/auth/validate', (req, res) => {
  const authHeader = req.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({
      valid: false,
      error: 'Missing or invalid authorization header'
    });
  }

  const token = authHeader.substring(7);

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    res.json({
      valid: true,
      user: decoded
    });
  } catch (error) {
    res.status(401).json({
      valid: false,
      error: 'Invalid or expired token'
    });
  }
});

// User info endpoint
app.get('/auth/userinfo', (req, res) => {
  const authHeader = req.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({
      error: 'Missing or invalid authorization header'
    });
  }

  const token = authHeader.substring(7);

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    res.json({
      sub: decoded.sub,
      username: decoded.username,
      email: decoded.email,
      scope: decoded.scope
    });
  } catch (error) {
    res.status(401).json({
      error: 'Invalid or expired token'
    });
  }
});

// Start server
app.listen(PORT, '0.0.0.0', () => {
  console.log(`Auth Service running on port ${PORT}`);
  console.log(`Health check: http://localhost:${PORT}/health`);
});

