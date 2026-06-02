# Requirements

This document details the functional and non-functional requirements of the _"What's for dinner?"_ application, including user stories, mockups, acceptance tests, and the domain model.

## User Stories

  - ### Smart Inventory Management

    ***User Story:*** `As a` busy home cook, `I want to` scan my grocery receipts or product barcodes, `So that` my digital pantry is updated automatically.

    ***User interface mockup:*** 

     <p align="center" justify="center">
    <img src="mockup/smart_inventory.png" width="30%"/>
    </p>

    ***Acceptance test:***
    - **Scenario: Successful Receipt Scan**
      - **Given** the user has the scan interface open and a legible grocery receipt
      - **When** the user aligns the receipt within the frame and clicks "Scan"
      - **Then** the system should identify the items
      - **And** display a confirmation list with names and quantities for validation.

  ***Value:*** Must have
  
  ***Effort:*** 8

- ### Bar Code & OCR Scanning

  ***User Story:***
  `As a` busy professional.
  `I want to` scan my grocery receipt using the device camera.
  `So that` my digital pantry is updated instantly without the need for manual data entry.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="mockup/mockup_ocr.png" width="50%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Viewfinder Performance**
    - **Given** I am on the screen to manage my receipts
    - **When** I tap the "Scan Receipt" button
    - **Then** the camera viewfinder should open and be ready to use within 2 seconds.
  - **Scenario: OCR Accuracy**
    - **Given** I have provided a high-contrast image of a receipt
    - **When** the system processes the receipt for text recognition
    - **Then** at least 90% of the individual items listed on the receipt should be correctly identified.
  - **Scenario: Automatic Categorization**
    - **Given** the system has successfully identified items from a scanned receipt
    - **When** the receipt data is populated in the app
    - **Then** each item should be automatically assigned to its correct category (e.g., "Dairy" for milk or "Meat" for steak).

  ***Value:*** Should have
  
  ***Effort:*** 8

- ### Expiration Date Tracking

  ***User Story:*** `As a` busy person, `I want to` receive recipe suggestions based on the ingredients in my pantry that are closest to expiring, `So that` I can reduce food waste and save money.

  ***User interface mockup:*** 

  <p align="center" justify="center">
    <img src="mockup/expiration_date.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Recipe Suggestion Based on Expiry**
    - **Given** the user has previously registered food items with their expiration dates
    - **When** the system analyzes the pantry data
    - **Then** the system should suggest recipes using the ingredients that are closest to expiring.

  ***Value:*** Must have
  
  ***Effort:*** 5

- ### Intelligent Recipe Finder

  ***User Story:*** `As a` person looking for meal ideas, `I want to` receive recipe suggestions based on the ingredients available in my pantry, `So that` I can easily decide what to cook without needing extra ingredients.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="mockup/recipe_finder.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Recipe Matching Available Ingredients**
    - **Given** the user has a list of ingredients stored in their pantry
    - **When** the user opens the Recipe Finder or searches for a recipe
    - **Then** the system should display recipes that match the available ingredients.

  ***Value:*** Must have
  
  ***Effort:*** 5

- ### Missing Ingredient Analysis

  ***User Story:*** `As a` user planning to cook a recipe, `I want` to see which ingredients I am missing or don’t have enough of, `So that` I can quickly know what I need to buy.

  ***User interface mockup:*** 

  <p align="center" justify="center">
    <img src="mockup/missing_ingredients.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Comparison of Recipe and Inventory**
    - **Given** the user has a list of ingredients stored in their pantry
    - **When** the user selects or views a recipe
    - **Then** the system should compare the recipe ingredients with the pantry
    - **And** clearly indicate which items are available, low in quantity, or missing.

  ***Value:*** Should have
  
  ***Effort:*** 8

- ### Automated Shopping List

  ***User Story:*** `As a` busy household manager, `I want` the system to automatically add items to my shopping list when stock is low, `So that` I never run out of essentials and don't have to spend time manually checking my pantry.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img alt="Image" src="https://github.com/user-attachments/assets/e9d4ca61-1780-4763-b01d-6a36c0e0de72" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Automatic Item Addition to Shopping List**
    - **Given** I have "Milk" in my inventory with a minimum threshold of 2
    - **And** I currently have 3 units in stock
    - **When** I update the inventory to reflect that 1 unit was used
    - **Then** "Milk" should be automatically added to my "Shopping List"
    - **And** I should receive a notification: "Milk is low on stock".

  ***Value:*** Could have
  
  ***Effort:*** 5

- ### Calorie & Nutrition Tracker

  > **Status: Removed from scope.** After evaluation during Sprint 3, the team concluded that this feature does not align with the application's core value proposition of inventory management and recipe discovery. It was deliberately excluded from the final release.

  ***User Story:*** `As a` user who keeps track of my diet, `I want` to track the number of calories and the nutrients I consume, `So that` it is easier for me to follow my dietary needs.

  ***User interface mockup:***
  
  <p align="center" justify="center">
    <img src="mockup/mockup_calorie_tracker.png" width="50%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Disclosure of Caloric Information**
    - **Given** that I have been recommended a recipe by the system
    - **When** I choose to cook that recipe
    - **Then** the system should disclose the amount of calories the recipe contains
    - **And** store the amount of calories that I consumed in that meal.

  ***Value:*** Could have

  ***Effort:*** 3

- ### Quantity Monitor

  ***User Story:*** `As a` meticulous meal planner, `I want to` log the exact amount of an ingredient I just used, `So that` my digital pantry updates its stock in real-time and I know exactly how much food I have left.

  ***User interface mockup:***
  <p align="center" justify="center">
    <img src="mockup/quantity_monitor.png" width="30%"/>
</p>

  ***Acceptance test:***
  - **Scenario: Manual Quantity Update**
    - **Given** I currently have "1000g of Rice" logged in my digital pantry
    - **When** I manually log that I consumed "250g" for dinner
    - **Then** the Quantity Monitor should instantly update the remaining stock of Rice to "750g".

  ***Value:*** Should have
  
  ***Effort:*** 5

- ### Community Recipe Reviews

  ***User Story:*** `As a` community-driven home cook, `I want to` rate recipes (1-5 stars) and leave comments about my experience, `So that` I can share my feedback and help other users make informed decisions.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="mockup/mockup_community_recipe_reviews.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Browsing Recipe Reviews**
    - **Given** I am browsing a new recipe for "Lasagna"
    - **When** I scroll down to the "Community Reviews" section
    - **Then** I should see the aggregated star rating (e.g., 4.5/5 stars)
    - **And** a list of user comments.

  ***Value:*** Could have
  
  ***Effort:*** 5

- ### Allergy Safe Recipe Finder

  ***User Story:*** `As a` user with allergies, `I want` the system to store my allergens, `So that` the recipes that get recommended to me are safe for my consumption. 
  
  ***User interface mockup:***
  
  <p align="center" justify="center">
    <img src="mockup/mockup_alergies.png" width="50%"/>
  </p>


  ***Acceptance test:***
  - **Scenario: Allergy Filtering**
    - **Given** that the user has updated the allergies in the preferences section
    - **When** the user searches for recipes
    - **Then** the system should not recommend recipes that contain the selected allergens.

  ***Value:*** Must have
  
  ***Effort:*** 5

- ### Amount of people on the meal

  ***User Story:*** `As a` host preparing a meal for multiple guests, `I want to` receive a complete meal suggestion with automatically adjusted ingredient quantities based on the number of people, `So that` I can cook efficiently for a group without manually calculating portions.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="mockup/amount_of_people.png" width="30%"/>
  </p>
  
  ***Acceptance test:***
  - **Scenario: Meal Suggestion for Multiple Guests**
    - **Given** the user has their pantry items updated in the application
    - **And** selects a number of guests
    - **When** the system generates a meal suggestion
    - **Then** the system should provide a complete meal with automatically adjusted ingredient quantities.

  ***Value:*** Could have
  
  ***Effort:*** 3

## User Survey Results

To better understand our target audience and validate our features, we conducted a user survey. The results guided our prioritization of the features mentioned above.

![Graph Survey](graphSurvey.png)

## User Research Interviews

As part of the final release validation, we conducted structured interviews with two external users who tested the completed application. The goal was to evaluate the overall user experience, feature usability, and satisfaction with the finished product.

Full transcripts are available in the [Interviews Document](INTERVIEWS.md).

## Domain model

<p align="center" justify="center">
  <img src="uml/uml_domain_model.png"/>
</p>

Classes:
- *User:* the central actor. It stores information from the user, like identity, nutrition goals and allergies. The AI will use this information to filter out recipes outside of the user's diet.

- *Review:* a feedback entity that links a user to a recipe. This allows the community to rate difficulty and taste, influencing the suggestions to others.

- *Inventory:* the digital pantry of the user that tracks the last update date to help the UI tell the user, "Your fridge data is 3 days old". 

- *InventoryItem:* represents a specific instance of a product.

- *Product:* template for food, containing the barcode, generic name and nutrititon data. When a receipt is scanne, the AI looks fot a matching Product to create an Inventory Item.

- *Recipe:* the blueprint for a meal, containing instruction and other information (like preparation time).

- *Ingredient:* defines what a recipe need, pointing to a product do the system can check if that product exists in the user's inventory.

- *ShoppingList:* container of all the missing products. It monitors the Inventory and can be set to be refilled automatically.

- *ShoppingListItem:* instance of and item the user needs to buy.
