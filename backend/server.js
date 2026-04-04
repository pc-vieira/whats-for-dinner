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

// API Endpoint to add a review to a recipe
app.post('/api/recipes/:id/reviews', async (req, res) => {
  try {
    const recipeId = req.params.id;
    const { rating, commentary } = req.body;
    
    if (!rating || rating < 1 || rating > 5) {
      return res.status(400).json({ error: 'Rating must be a number between 1 and 5' });
    }

    const recipe = await Recipe.findById(recipeId);
    if (!recipe) {
      return res.status(404).json({ error: 'Recipe not found' });
    }

    recipe.reviews.push({ rating, commentary });

    const totalReviews = recipe.reviews.length;
    const ratingSum = recipe.reviews.reduce((sum, rev) => sum + rev.rating, 0);
    recipe.averageRating = ratingSum / totalReviews;

    await recipe.save();
    
    res.status(201).json(recipe);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error adding review' });
  }
});

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Server is running accurately on http://localhost:${PORT}`);
});
