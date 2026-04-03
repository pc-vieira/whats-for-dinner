const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');

const Recipe = require('./models/Recipe');
require('./models/User'); // Ensure schemas are registered
require('./models/Category'); // Ensure schemas are registered

const app = express();
app.use(cors());
app.use(express.json());

const MONGO_URI = 'mongodb://localhost:27017/recipes_db';

// Connect to MongoDB
mongoose.connect(MONGO_URI)
  .then(() => console.log('Connected to MongoDB via Express.'))
  .catch((err) => console.error('MongoDB connection error:', err));

// API Endpoint to get populated recipes
app.get('/api/recipes', async (req, res) => {
  try {
    const recipes = await Recipe.find()
      .populate('author')
      .populate('category')
      .exec();
    res.json(recipes);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error fetching recipes' });
  }
});

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Server is running accurately on http://localhost:${PORT}`);
});
