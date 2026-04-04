const axios = require('axios');
const mongoose = require('mongoose');
const User = require('./models/User');
const Category = require('./models/Category');
const Recipe = require('./models/Recipe');

// MongoDB connection string
const MONGO_URI = 'mongodb://localhost:27017/recipes_db';

const syncRecipes = async () => {
  try {
    console.log('Connecting to MongoDB...');
    await mongoose.connect(MONGO_URI);
    console.log('Connected correctly to MongoDB.');

    // Step 1: Ensure an Admin user exists
    let adminUser = await User.findOne({ email: 'admin@recipes.com' });
    if (!adminUser) {
      adminUser = new User({
        name: 'Admin',
        email: 'admin@recipes.com'
      });
      await adminUser.save();
      console.log('Admin user created with ID:', adminUser._id);
    } else {
      console.log('Admin user found with ID:', adminUser._id);
    }

    // Step 2: Fetch a random recipe from TheMealDB API
    console.log('Fetching recipe from TheMealDB API...');
    const response = await axios.get('https://www.themealdb.com/api/json/v1/1/random.php');
    
    if (!response.data || !response.data.meals || response.data.meals.length === 0) {
      console.log('No meals found from API.');
      return;
    }

    const meal = response.data.meals[0];
    console.log(`Fetched meal: ${meal.strMeal}`);

    // Step 3: Normalize ingredients and measures
    const ingredients = [];
    for (let i = 1; i <= 20; i++) {
      const ingredient = meal[`strIngredient${i}`];
      const measure = meal[`strMeasure${i}`];
      
      // Ignore empty or null fields
      if (ingredient && ingredient.trim() !== '') {
        const ingString = measure && measure.trim() !== '' 
            ? `${measure.trim()} ${ingredient.trim()}` 
            : ingredient.trim();
        ingredients.push(ingString);
      }
    }

    // Step 4: Handle the category reference
    const categoryName = meal.strCategory;
    let category = null;
    
    if (categoryName) {
      category = await Category.findOne({ name: categoryName });
      if (!category) {
        category = new Category({ name: categoryName });
        await category.save();
        console.log(`Created new category: ${categoryName} with ID: ${category._id}`);
      } else {
        console.log(`Found existing category: ${categoryName} with ID: ${category._id}`);
      }
    }

    // Step 5: Save the recipe to the database
    const randomRating = Math.floor(Math.random() * 5) + 1;
    const newRecipe = new Recipe({
      title: meal.strMeal,
      ingredients: ingredients,
      instructions: meal.strInstructions,
      prepTime: 30, // TheMealDB does not provide prep time, using a placeholder
      author: adminUser._id,
      category: category ? category._id : undefined,
      reviews: [
        { rating: randomRating, commentary: 'Great recipe! Automatically generated review.' }
      ],
      averageRating: randomRating
    });

    await newRecipe.save();
    console.log(`Successfully saved recipe: ${newRecipe.title} with ID: ${newRecipe._id}`);

  } catch (error) {
    console.error('Error during synchronization:', error.message);
  } finally {
    await mongoose.disconnect();
    console.log('Disconnected from MongoDB.');
  }
};

// Execute sync
if (require.main === module) {
    syncRecipes();
}

module.exports = syncRecipes;
