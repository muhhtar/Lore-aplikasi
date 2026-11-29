/** Express app: middleware global, routing, static uploads, error handler. */
require('dotenv').config();
const path = require('path');
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const memoryRoutes = require('./routes/memoryRoutes');
const albumRoutes = require('./routes/albumRoutes');
const peopleRoutes = require('./routes/peopleRoutes');
const capsuleRoutes = require('./routes/capsuleRoutes');
const settingsRoutes = require('./routes/settingsRoutes');
const studioRoutes = require('./routes/studioRoutes');
const socialRoutes = require('./routes/socialRoutes');
const errorHandler = require('./middleware/errorHandler');

const app = express();

app.use(
  cors({
    origin: process.env.CLIENT_ORIGIN ? process.env.CLIENT_ORIGIN.split(',') : true,
  })
);
app.use(express.json({ limit: '1mb' }));

// File yang di-upload (foto, audio, ilustrasi AI).
app.use(
  '/uploads',
  express.static(path.join(__dirname, '..', 'uploads'), {
    maxAge: '7d',
    immutable: true,
  })
);

app.get('/api/health', (req, res) => res.json({ status: 'ok', time: new Date().toISOString() }));

app.use('/api/auth', authRoutes);
app.use('/api/memories', memoryRoutes);
app.use('/api/albums', albumRoutes);
app.use('/api/people', peopleRoutes);
app.use('/api/capsules', capsuleRoutes);
app.use('/api/settings', settingsRoutes);
app.use('/api/studio', studioRoutes);
app.use('/api', socialRoutes);

// 404 route API.
app.use('/api', (req, res) => res.status(404).json({ error: 'Endpoint tidak ditemukan' }));

app.use(errorHandler);

module.exports = app;
