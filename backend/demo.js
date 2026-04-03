const mongoose = require('mongoose');
const Recipe = require('./models/Recipe');
require('./models/User'); // Ensure User schema is registered
require('./models/Category'); // Ensure Category schema is registered

const MONGO_URI = 'mongodb://localhost:27017/recipes_db';

const runDemo = async () => {
  try {
    console.log('Connecting to MongoDB...');
    await mongoose.connect(MONGO_URI);
    console.log('Connected accurately to MongoDB.');

    console.log('Fetching recipes to demonstrate population...');
    
    // Demonstrate querying with populated references as requested
    const recipes = await Recipe.find()
      .populate('author')
      .populate('category')
      .exec();

    console.log(`Found ${recipes.length} recipes in the database:\\n`);

    recipes.forEach((recipe, index) => {
      console.log(`--- Recipe ${index + 1} ---`);
      console.log(`Title: ${recipe.title}`);
      console.log(`Category: ${recipe.category ? recipe.category.name : 'None'}`);
      console.log(`Author: ${recipe.author ? recipe.author.name : 'Unknown'} (${recipe.author ? recipe.author.email : 'N/A'})`);
      console.log(`Ingredients: ${recipe.ingredients.length}`);
      console.log(`Prep Time: ${recipe.prepTime} mins`);
      console.log('-------------------\\n');
    });

  } catch (error) {
    console.error('Error during demo query:', error.message);
  } finally {
    await mongoose.disconnect();
    console.log('Disconnected from MongoDB.');
  }
};

if (require.main === module) {
    runDemo();
}

module.exports = runDemo;
