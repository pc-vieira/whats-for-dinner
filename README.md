<!-- Template file for README.md for LEIC-ES-2025-26 -->

> [!NOTE] In this file, you will find the structure you should follow to document your mobile app in the README.md file for LEIC-ES-2025-26. It is a single file with guidelines, as comments, only seen in Edit mode, not in Preview mode. You can add more sections, but for assessment reasons and automation, please make sure to include all sections of this template. Your professors will clarify about specificities of your app.

# _"What's for dinner?"_ Development Report

Welcome to the documentation of _"What's for dinner?"_!

This Software Development Report, tailored for LEIC-ES-2025-26, provides comprehensive details about _"What's for dinner?"_, starting from an high-level vision and going into low-level implementation decisions. 

It is organised by the following activities: 

* [Business modeling](#Business-Modelling) 
  * [Product Vision](#Product-Vision)
  * [Features and Assumptions](#Features-and-Assumptions)
* [Requirements](#Requirements)
  * [User stories](#User-stories)
  * [Domain model](#Domain-model)
  * [User interfaces](#User-interfaces)
* [Architecture and Design](#Architecture-And-Design) 
  * [Logical architecture](#Logical-Architecture)
  * [Physical architecture](#Physical-Architecture)
  * [Functional prototype](#Functional-Prototype)
* [Quality Assurance](#Quality-Assurance) 
  * [Engineering Standards](#Engineering-Standards)
  * [Automation and Development Tools](#Automation-and-Development-Tools)
  * [CI/CD Pipeline](#CICD-Pipeline)
  * [Static Analysis](#Static-Analysis)
* [Project management](#Project-Management)
  * [Sprint 0](#Sprint-0)
  * [Sprint 1](#Sprint-1)
  * [Sprint 2](#Sprint-2)
  * [Sprint 3](#Sprint-3)
  * [Final Release](#Final-Release)

Contributions are expected to be made exclusively by the initial team, but we may open them to the community, after the course, in all areas and topics: requirements, technologies, development, experimentation, testing, etc.

Please contact us!

Thank you!

* António Cardoso (up202407068@edu.fe.up.pt)
* Rafael Fernandes (up202407231@edu.fe.up.pt)
* Rafael Correia (up202404127@edu.fe.up.pt)
* Pedro Vieira (up202407613@edu.fe.up.pt)
* Viacheslav-Illia Detsyk (up202412740@edu.fe.up.pt)

[Happiness meters](https://docs.google.com/spreadsheets/d/1_KaVr3WbHCTAYZguzcg88yvtCbro02q5kd8nh8YQWoQ/edit?usp=sharing)

---
## Business Modelling

Business modeling in software development involves defining the product's vision, understanding market needs, aligning features with user expectations, and setting the groundwork for strategic planning and execution.

### Product Vision

<!-- 
Start by defining a clear and concise product vision for your app, to help members of the team, contributors, and users into focusing their often disparate views into a concise, visual, and short textual form. 

The vision should provide a "high concept" of the product for marketers, developers, and managers.

A product vision describes the essential of the product and sets the direction to where a product is headed, and what the product will deliver in the future. 

**We favor a catchy and concise statement, ideally one sentence.**

We suggest you use the product vision template described in the following link:
* [How To Create A Convincing Product Vision To Guide Your Team, by uxstudioteam.com](https://uxstudioteam.com/ux-blog/product-vision/)

To learn more about how to write a good product vision, please read:
* [Vision, by scrumbook.org](http://scrumbook.org/value-stream/vision.html)
* [Product Management: Product Vision, by ProductPlan](https://www.productplan.com/glossary/product-vision/)
* [20 Inspiring Vision Statement Examples (2019 Updated), by lifehack.org](https://www.lifehack.org/articles/work/20-sample-vision-statement-for-the-new-startup.html)
-->

For families and individuals looking to optimize their food management and who are too busy to monitor the food they still have at home, 'What's for dinner?' is a smart inventory and nutrition management mobile application. Unlike manual logging or static shopping lists, our product automates stock control through scanning and AI. In this way, food waste is combated and the daily 'What's for dinner?' decision is simplified based on what the user actually has at home.

### Features and Assumptions
<!-- 
Indicate an  initial/tentative list of high-level features - high-level capabilities or desired services of the system that are necessary to deliver benefits to the users.
 - Feature XPTO - a few words to briefly describe the feature
 - Feature ABCD - ...
...

Optionally, indicate an initial/tentative list of assumptions that you are doing about the app and dependencies of the app to other systems.
-->

- **Feature "Smart Inventory Management":** A digital pantry that tracks food items currently in stock, categorized by storage type.
- **Feature "Barcode & OCR Scanning":** Automated data entry using the device's camera to scan barcodes or read grocery receipts to update stock levels instantly.
- **Feature "Expiration Date Tracking":** A monitoring system that logs expiration dates and sends push notifications to users before products expire.
- **Feature "Intelligent Recipe Finder":** A search engine that suggests meals based on avaliable ingredients, prioritizing items that are close to their expiration date.
- **Feature "Missing Ingredient Analysis":** A comparison tool that checks chosen recipes against current inventory and highlights exactly what the user needs to buy.
- **Feature "Automated Shopping List":** A dynamic list that automatically adds products when they are marked as "out of stock" or reach a minimum quantity threshold.
- **Feature "Calorie & Nutrition Tracker":** A secondary module to log daily food intake and monitor caloric goals and basic nutritional macros.
- **Feature "Quantity Monitor":** A real-time counter for individual items that updates as the user logs theis consumption
- **Feature "Community Recipe Reviews":** A feedback system allowing users to rate recipes (1-5 stars) and leave comments regarding taste, difficulty, or potential ingredient substitutions.
- **Feature "Alergie Safe Recipe Finder":** A tool that checks if the chosen recipes contain any of the allergens defined by the user and hides the ones that do.
- **Feature "Amount of people on the meal":** Allows the user to specify how many people will attend the meal so the program can make appropriate suggestions based on the available food and the type of meal.

## Requirements

### User Stories
<!-- 
In this section you should describe all kinds of requirements for your module: functional and non-functional requirements.

For LEIC-ES-2025-26, the requirements will be gathered and documented as user stories. 

Please add in this section a concise summary of all the user stories (not each user story!).

**User stories as GitHub Project Items**
The user stories themselves should be created and described as items in your GitHub Project with the label "user story". 

A user story is a description of a desired functionality told from the perspective of the user or customer. A starting template for the description of a user story is *As a < user role >, I want < goal > so that < reason >.*

Name the item with either the full user story or a shorter name (recommended). In the “comments” field, add relevant notes, mockup images, and acceptance test scenarios, linking to the acceptance tests when available, and finally estimate value and effort.

**INVEST in good user stories**. 
You may add more details after, but the shorter and complete, the better. In order to decide if the user story is good, please follow the [INVEST guidelines](https://xp123.com/articles/invest-in-good-stories-and-smart-tasks/).

**User interface mockups**.
After the user story text, you should add a draft of the corresponding user interfaces, a simple mockup or draft, if applicable.

**Acceptance tests**.
For each user story you should write also the acceptance tests (textually in [Gherkin](https://cucumber.io/docs/gherkin/reference/)), i.e., a description of scenarios (situations) that will help to confirm that the system satisfies the requirements addressed by the user story.

**Value and effort**.
At the end, it is good to add a rough indication of the value of the user story to the customers (e.g. [MoSCoW](https://en.wikipedia.org/wiki/MoSCoW_method) method) and the team should add an estimation of the effort to implement it using points in a kind-of-a Fibonnacci scale (1,2,3,5,8,13,20,40, no idea).

-->

  - #### Smart Inventory Management

    ***User Story:*** `As a` busy home cook, `I want to` scan my grocery receipts or product barcodes, `So that` my digital pantry is updated automatically.

    ***User interface mockup:*** 

     <p align="center" justify="center">
    <img src="docs/mockup/smart_inventory.png" width="30%"/>
    </p>

    ***Acceptance test:***
    - **Scenario: Successful Receipt Scan**
      - **Given** the user has the scan interface open and a legible grocery receipt
      - **When** the user aligns the receipt within the frame and clicks "Scan"
      - **Then** the system should identify the items
      - **And** display a confirmation list with names and quantities for validation.

  ***Value:*** Must have
  
  ***Effort:*** 8

- #### Bar Code & OCR Scanning

  ***User Story:***
  `As a` busy professional.
  `I want to` scan my grocery receipt using the device camera.
  `So that` my digital pantry is updated instantly without the need for manual data entry.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="docs/mockup/mockup_ocr.png" width="50%"/>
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

- #### Expiration Date Tracking

  ***User Story:*** `As a` busy person, `I want to` receive recipe suggestions based on the ingredients in my pantry that are closest to expiring, `So that` I can reduce food waste and save money.

  ***User interface mockup:*** 

  <p align="center" justify="center">
    <img src="docs/mockup/expiration_date.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Recipe Suggestion Based on Expiry**
    - **Given** the user has previously registered food items with their expiration dates
    - **When** the system analyzes the pantry data
    - **Then** the system should suggest recipes using the ingredients that are closest to expiring.

  ***Value:*** Must have
  
  ***Effort:*** 5

- #### Intelligent Recipe Finder

  ***User Story:*** `As a` person looking for meal ideas, `I want to` receive recipe suggestions based on the ingredients available in my pantry, `So that` I can easily decide what to cook without needing extra ingredients.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="docs/mockup/recipe_finder.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Recipe Matching Available Ingredients**
    - **Given** the user has a list of ingredients stored in their pantry
    - **When** the user opens the Recipe Finder or searches for a recipe
    - **Then** the system should display recipes that match the available ingredients.

  ***Value:*** Must have
  
  ***Effort:*** 5

- #### Missing Ingredient Analysis

  ***User Story:*** `As a` user planning to cook a recipe, `I want` to see which ingredients I am missing or don’t have enough of, `So that` I can quickly know what I need to buy.

  ***User interface mockup:*** 

  <p align="center" justify="center">
    <img src="docs/mockup/missing_ingredients.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Comparison of Recipe and Inventory**
    - **Given** the user has a list of ingredients stored in their pantry
    - **When** the user selects or views a recipe
    - **Then** the system should compare the recipe ingredients with the pantry
    - **And** clearly indicate which items are available, low in quantity, or missing.

  ***Value:*** Should have
  
  ***Effort:*** 8

- #### Automated Shopping List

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

- #### Calorie & Nutrition Tracker

  ***User Story:*** `As a` user who keeps track of my diet, `I want` to track the number of calories and the nutrients I consume, `So that` it is easier for me to follow my dietary needs.

  ***User interface mockup:***
  
  <p align="center" justify="center">
    <img src="docs/mockup/mockup_calorie_tracker.png" width="50%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Disclosure of Caloric Information**
    - **Given** that I have been recommended a recipe by the system
    - **When** I choose to cook that recipe
    - **Then** the system should disclose the amount of calories the recipe contains
    - **And** store the amount of calories that I consumed in that meal.

  ***Value:*** Could have
  
  ***Effort:*** 3

- #### Quantity Monitor

  ***User Story:*** `As a` meticulous meal planner, `I want to` log the exact amount of an ingredient I just used, `So that` my digital pantry updates its stock in real-time and I know exactly how much food I have left.

  ***User interface mockup:***
  <p align="center" justify="center">
    <img src="docs/mockup/quantity_monitor.png" width="30%"/>
</p>

  ***Acceptance test:***
  - **Scenario: Manual Quantity Update**
    - **Given** I currently have "1000g of Rice" logged in my digital pantry
    - **When** I manually log that I consumed "250g" for dinner
    - **Then** the Quantity Monitor should instantly update the remaining stock of Rice to "750g".

  ***Value:*** Should have
  
  ***Effort:*** 5

- #### Community Recipe Reviews

  ***User Story:*** `As a` community-driven home cook, `I want to` rate recipes (1-5 stars) and leave comments about my experience, `So that` I can share my feedback and help other users make informed decisions.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="docs/mockup/mockup_community_recipe_reviews.png" width="30%"/>
  </p>

  ***Acceptance test:***
  - **Scenario: Browsing Recipe Reviews**
    - **Given** I am browsing a new recipe for "Lasagna"
    - **When** I scroll down to the "Community Reviews" section
    - **Then** I should see the aggregated star rating (e.g., 4.5/5 stars)
    - **And** a list of user comments.

  ***Value:*** Could have
  
  ***Effort:*** 5

- #### Allergy Safe Recipe Finder

  ***User Story:*** `As a` user with allergies, `I want` the system to store my allergens, `So that` the recipes that get recommended to me are safe for my consumption. 
  
  ***User interface mockup:***
  
  <p align="center" justify="center">
    <img src="docs/mockup/mockup_alergies.png" width="50%"/>
  </p>


  ***Acceptance test:***
  - **Scenario: Allergy Filtering**
    - **Given** that the user has updated the allergies in the preferences section
    - **When** the user searches for recipes
    - **Then** the system should not recommend recipes that contain the selected allergens.

  ***Value:*** Must have
  
  ***Effort:*** 5

- #### Amount of people on the meal

  ***User Story:*** `As a` host preparing a meal for multiple guests, `I want to` receive a complete meal suggestion with automatically adjusted ingredient quantities based on the number of people, `So that` I can cook efficiently for a group without manually calculating portions.

  ***User interface mockup:***

  <p align="center" justify="center">
    <img src="docs/mockup/amount_of_people.png" width="30%"/>
  </p>
  
  ***Acceptance test:***
  - **Scenario: Meal Suggestion for Multiple Guests**
    - **Given** the user has their pantry items updated in the application
    - **And** selects a number of guests
    - **When** the system generates a meal suggestion
    - **Then** the system should provide a complete meal with automatically adjusted ingredient quantities.

  ***Value:*** Could have
  
  ***Effort:*** 3

### User Survey Results

To better understand our target audience and validate our features, we conducted a user survey. The results guided our prioritization of the features mentioned above.

![Graph Survey](docs/graphSurvey.png)

### Domain model

<!-- 
To better understand the context of the software system, it is useful to have a simple UML class diagram with all and only the key concepts (names, attributes) and relationships involved of the problem domain addressed by your app. 
Also provide a short textual description of each concept (domain class). 

Example:
 <p align="center" justify="center">
  <img src="https://github.com/FEUP-LEIC-ES-2022-23/templates/blob/main/images/DomainModel.png"/>
</p>
-->

<p align="center" justify="center">
  <img src="docs/uml/uml_domain_model.png"/>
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

## Architecture and Design
<!--
The architecture of a software system encompasses the set of key decisions about its organization. 

A well written architecture document is brief and reduces the amount of time it takes new programmers to a project to understand the code to feel able to make modifications and enhancements.

To document the architecture requires describing the decomposition of the system in their parts (high-level components) and the key behaviors and collaborations between them. 

In this section you should start by briefly describing the components of the project and their interrelations. You should describe how you solved typical problems you may have encountered, pointing to well-known architectural and design patterns, if applicable.
-->


### Logical architecture
<!--
The purpose of this subsection is to document the high-level logical structure of the code (Logical View), using a UML diagram with logical packages, without the worry of allocating to components, processes or machines.

It can be beneficial to present the system in a horizontal decomposition, defining layers and implementation concepts, such as the user interface, business logic and concepts.

Example of _UML package diagram_ showing a _logical view_ of the Eletronic Ticketing System (to be accompanied by a short description of each package):
-->

<div align="center">
  <img width="590" height="314" alt="umlLogicalArchitecture" src="https://github.com/user-attachments/assets/ba15f0a4-6923-4b45-8e18-b065914bf80b" />
</div>


The logical architecture of *"What's for dinner?"* is structured using a strict layered architectural pattern. This approach ensures a clean separation of concerns, making the codebase easier to maintain, test, and scale as new features are added.

* **Presentation Layer (UI):** This top layer contains all the Flutter widgets and screens the user interacts with. It is divided into functional areas such as the `InventoryUI` for pantry management, `RecipeUI` for meal discovery, and `ScannerUI` for receipt processing. This layer strictly handles input and data visualization, delegating all complex logic to the layers below.

* **Business Logic Layer (Services):** Acting as the core engine of the application, this layer processes data and enforces domain rules. Key components include the `InventoryManager`, which automates stock control and shopping list updates; the `RecipeEngine`, which cross-references available ingredients with user allergies to suggest safe meals; and the `ScanningProcessor`, which handles the heavy lifting of the OCR data processing.

* **Data Access Layer (Repositories):** This bottom layer entirely abstracts the data storage mechanisms from the rest of the application. Components like the `UserRepository`, `InventoryRepository`, and `RecipeRepository` are responsible for executing data operations and securely communicating with our Firebase backend and external APIs.

**Dependencies:** The system follows a strict top-down dependency flow. The Presentation layer only communicates with the Business Logic layer, which in turn requests or saves data through the Data Access layer. This decoupling ensures that our UI components are completely unaware of Firebase, making our application highly adaptable.


### Physical architecture

**Deployment diagram:**
- The diagram below shows the user device, Firebase cloud services, and external APIs, along with the secure connections between them.

<p align="center" justify="center">
  <img src="docs/uml/physical-architecture.png" width="100%"/>
</p>

The physical architecture of _"What's for dinner?"_ is based on a client-cloud model using Firebase as the backend. The main components are:

- **User Device:** Runs the Flutter mobile app. Handles all user interactions, camera access for scanning, and local state management using the Provider package.
- **Firebase Cloud:** Provides authentication (Firebase Auth) and real-time data storage (Cloud Firestore). All user data, including meals/recipes, inventory, and user profiles, is securely stored and synchronized here.
- **External APIs:** The app may connect to third-party APIs (such as barcode lookup, OCR, or nutrition/recipe services) directly from the device using HTTPS requests.

**Communication:**
- The app communicates with Firebase and external APIs using secure HTTPS requests.
- All sensitive operations (sign-in, data sync, etc.) are encrypted and authenticated via Firebase.

### Functional prototype
<!--
To help on validating all the architectural, design and technological decisions made, we usually implement a functional prototype, a thin vertical slice of the system integrating as much technologies as we can.

In this subsection please describe which feature, or part of it, you have implemented, and how, together with a snapshot of the user interface, if applicable.

At this phase, instead of a complete user story, you can simply implement a small part of a feature that demonstrates thay you can use the technology, for example, show a screen with the app credits (name and authors).
-->

To validate our architectural and technological decisions, we implemented a functional prototype that represents a vertical slice of the application. The goal was to ensure seamless integration between the Flutter frontend, Firebase services, and native device hardware.

First, we integrated **Firebase Authentication** to handle secure user sign-in and registration, allowing us to manage user sessions reliably. We also set up **Cloud Firestore** as our real-time database, where we store and sync recipe data. This allows the app to reflect changes instantly across devices without manual refreshing.

On the Flutter side, we successfully integrated native hardware capabilities. We used the **Camera** package to implement a scanner interface (`lib/camera_screen.dart`), which is essential for our future OCR-based receipt scanning feature.

Finally, we connected these components in a dedicated **Recipes Screen** (`lib/database_screen.dart`). This screen uses a `StreamBuilder` to listen to Firestore updates in real-time, fetching recipes along with their metadata (such as average ratings and author names) and displaying them in a dynamic, responsive list. This prototype confirms that our entire data flow — from authentication to real-time database syncing and hardware access — is fully operational!

<div align="center">
  <img src="docs/screenshots/login_screen_prototype.png" width="30%" />
  <img src="docs/screenshots/registation_screen_prototype.png" width="30%" />
  <p>The Login/Registration Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="docs/screenshots/camera_screen_prototype.png" width="30%" />
  <p>The Camera Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="docs/screenshots/food_screen_prototype.png" width="30%" />
  <img src="docs/screenshots/add_food_screen_prototype.png" width="30%" />
  <p>The Food Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="docs/screenshots/recipes_screen_prototype.png" width="30%" />
  <p>The Recipes Screen Prototype</p>
</div>

---

## Project management
<!--
Software project management is the art and science of planning and leading software projects, in which they are planned, implemented, monitored and controlled.

In the context of ESOF, we recommend each team to adopt a set of project management practices and tools capable of registering tasks, assigning tasks to team members, adding estimations to tasks, monitor tasks progress, and therefore being able to track their projects.

Common practices of managing agile software development with Scrum are: backlog management, release management, estimation, Sprint planning, Sprint development, acceptance tests, and Sprint retrospectives.

You can find below information and references related with the project management: 

* Backlog management: Product backlog and Sprint backlog in a [Github Projects board](https://github.com/orgs/FEUP-LEIC-ES-2023-24/projects/64);
* Release management: [v0](#), v1, v2, v3, ...;
* Sprint planning and retrospectives: 
  * plans: screenshots of Github Projects board at begin and end of each Sprint;
  * retrospectives: meeting notes in a document in the retrospective, addressing the following questions:
    * Did well: things we did well and should continue;
    * Do differently: things we should do differently and how;
    * Puzzles: things we don’t know yet if they are right or wrong;
    * list of a few improvements to implement next Sprint;

-->

* Backlog management: Product backlog and Sprint backlog in a [Github Projects board](https://github.com/orgs/LEIC-ES-2025-26-2LEIC09/projects/1/views/1);
* Release management: [v0](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v0-prototype), [v1](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v1), v2, v3, ...;

### Sprint 0

**Dates:** 25/03/2026 to 08/04/2026
**Release Target:** [v0 (Prototype)](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v0-prototype)

#### Sprint Planning & Progress
* **Beginning of Sprint:**
  ![Sprint 0 Start Board](<docs/board/sprint0begin.png>)

* **End of Sprint:**
  ![Sprint 0 End Board](<docs/board/sprint0end.png>)

#### Sprint Retrospective

* **Did well:**
  * Brainstormed a solid project vision and drafted a good set of initial user stories.
  * Got our logical and physical architectures mapped out early so everyone knows how the pieces actually fit together.
  * Got the full-stack setup running — the Flutter app is reliably communicating with Firebase.
  * Setup Firestore collections with mock data, which made testing the models way easier.
  * Managed to get the camera and audio plugins working in the app right out of the gate.
  * Setup Firebase for authentication and as a real-time database.
  * Implemented Login and Sign Up screens with proper validation and error handling.

* **Do differently:**
  * We need to finalize the database schemas and API responses *before* building the Flutter UI. We wasted time rewriting the frontend models every time the backend changed.

* **Puzzles:**
  * Still evaluating if our OCR approach for the real-life receipts scanner will meet the 90% accuracy goal defined in the acceptance test.
  * Still unsure exactly how the external TheMealDB API limits will affect our data populations if the application grows.

* **Improvements for next Sprint:** 
  1. Standardize our error handling in Flutter to gracefully manage network issues and backend timeouts.
  2. Set up some basic UI tests for Flutter before the codebase gets too messy.
  3. Refactor the `DatabaseScreen` prototype into smaller, reusable widget components to prepare for further UI implementation.

#### Testing

  We prioritize quality through a combination of unit, widget, and integration testing.

  ##### Unit & Widget Testing
  We use the standard Flutter test framework to verify the behavior of individual components and widgets.
  - **Auth Service Tests:** Verify that login/registration logic interacts correctly with Firebase.
  - **UI Component Tests:** Ensure that input validation and error messages are displayed correctly in the Login and Register screens.

  ##### Integration Testing
  We use `integration_test` to verify complete user flows on real devices or emulators.
  - **Add Food Flow:** Verifies the complete process of adding an item to the inventory, from camera scanning to database update.

  ##### Known Bugs & Issues

  1. **ADB Permissions:** Some Linux environments may require manual UDEV rule configuration for Android device recognition.
  2. **OCR Accuracy:** The receipt scanning feature currently has variable accuracy depending on lighting conditions and receipt font.
  3. **Firebase Initialization:** In rare cases, the app may fail to initialize if there's no internet connection on first boot.

### Sprint 1

**Dates:** 08/04/2026 to 22/04/2026
**Release Target:** [v1](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v1)

#### Sprint Planning & Progress
* **Beginning of Sprint:** ![Sprint 1 Start Board](<docs/board/sprint1begin.png>)

* **End of Sprint:** ![Sprint 1 End Board](<docs/board/sprint1end.png>)

#### Sprint Retrospective

* **Did well:**
  * **Core Feature Delivery:** Fully implemented the "Must Have" features: **Allergy Safe Recipe Finder**, **Intelligent Recipe Finder**, and **Expiration Date Tracking**.
  * **Automated Inventory:** Successfully integrated the **Smart Inventory Management** using the Open Food Facts API and the `mobile_scanner` package for automatic pantry updates via barcode scanning.
  * **Infrastructure & Quality:** Introduced **pre-commit hooks** to automate linting and formatting, and created a robust suite of **unit tests** for the Auth, Firestore, Camera, and Receipt Scan services.
  * **Database Readiness:** Initially populated the Firestore database with real recipes, allowing us to test the filtering algorithms under realistic conditions.
  * **Architecture Refinement:** Refined our **Physical Architecture diagram** based on professor feedback to accurately reflect our client-cloud model and secure HTTPS communication.

* **Do differently:**
  * We experienced severe merge conflicts in shared files (specifically `DatabaseScreen` and `HomeScreen`), which led to syntax errors and duplicated code. We must improve coordination on shared UI files.
  * Establish a more consistent, daily schedule for merging feature branches into the `main` branch to avoid massive integration headaches at the end of the sprint.

* **Puzzles:**
  * Optimizing the performance of the Intelligent Recipe Finder as the remote recipe database grows.
  * Determining the best UI/UX pattern for displaying multiple expiration warnings simultaneously without cluttering the screen.
  * Addressing the lack of navigation flow between specialized screens (e.g., inability to navigate directly from Preferences back to the Intelligent Recipe Finder).
  * Ensuring our extensive service mocks remain accurate if the live Firebase database structure evolves.

* **Improvements for next Sprint:** 1. Finalize the Missing Ingredient Analysis tool.
  2. Implement push notifications for expiring food items.
  3. Expand our integration testing, as our current test suite relies heavily on isolated mocks.

#### Testing

We prioritize quality through a combination of unit, widget, and integration testing. During this sprint, we heavily focused on isolating and testing our core logic.

##### Unit & Widget Testing
* **Service Layer Tests:** Implemented comprehensive unit tests for `AuthService`, `RealCameraService`, and `FirestoreService`. We successfully isolated these tests from external hardware and live databases using the `mocktail` package and `FakeFirebaseFirestore`.
* **API & Mock HTTP Tests:** Verified the `OpenFoodFactsService` by mocking HTTP responses to ensure graceful handling of API failures (network issues, missing products, invalid JSON) and correct display name formatting.
* **Model Serialization Tests:** Verified the parsing logic of the `Food` and `ScannedItem` models. Assured that varying date formats do not cause silent failures and that default scanning values function correctly.
* **Filter Logic Tests:** Verified that the Allergy Safe Recipe Finder correctly excludes recipes containing user-defined allergens.

##### Integration Testing
* **Recipe Discovery Flow:** Tested the complete flow from updating the pantry inventory to receiving accurate, safe meal suggestions via the Intelligent Recipe Finder.

##### Known Bugs & Issues
1. **Navigation Bug:** Users are currently forced to return to the home menu to navigate between the Preferences and Intelligent Recipe Finder screens.
2. **UI Clutter:** Displaying more than three expiration warnings at once causes slight UI overlapping on smaller device screens.


### Sprint 2

**Dates:** 22/04/2026 to 13/05/2026
**Release Target:** [v2](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v2)

#### Sprint Planning & Progress
* **Beginning of Sprint:** ![Sprint 2 Start Board](<docs/board/sprint2begin.png>)

* **End of Sprint:** ![Sprint 2 End Board](<docs/board/sprint2end.png>)

#### Sprint Retrospective

* **Did well:**
  * **Coverage Milestone:** Achieved the target **60% code coverage** across the entire Flutter test suite.
  * **Community Interaction:** Fully implemented the **Community Recipe Reviews** feature, allowing real-time ratings and comments via Firestore.
  * **UX Refinement:** Refactored the **Intelligent Recipe Finder** and **Recipe Detail** screens with a more modern design, including "Use First" badges for expiring ingredients.
  * **Architecture Quality:** Refactored the **Scan Receipt Screen** to eliminate code duplication and improve state management, making the OCR flow more robust.
  * **Dynamic Scaling:** Implemented the **Guest Count** logic, which dynamically updates ingredient availability statuses based on the number of people.

* **Do differently:**
  * **Linting Management:** We addressed linting warnings late in the sprint; integrating `flutter analyze` earlier in the local workflow would have prevented the final rush.
  * **Mock Complexity:** Some widget tests became overly complex due to heavy Firestore mocking. We should explore more streamlined testing patterns for data-heavy widgets.

* **Improvements for next Sprint:** 
  1. Finalize the **Missing Ingredient Analysis** tool's UI.
  2. Implement **Push Notifications** for expiring items.
  3. Explore advanced OCR enhancements for low-light receipt scanning.

#### Testing

We achieved a significant milestone by reaching **60% code coverage**. Our testing strategy focused on both stability and feature completeness.

##### Unit & Widget Testing
* **Service Layer Hardening:** Updated tests for `FirestoreService` and `InventoryService` to handle complex data types and edge cases in receipt scanning.
* **UI Stability:** Implemented widget tests for `IntelligentRecipeFinderScreen`, `RecipeDetailScreen`, and `FoodDetailScreen`, ensuring that dynamic UI elements (like guest count adjustments) behave correctly.
* **Mocktail & Fakes:** Leveraged `mocktail` and `FakeFirebaseFirestore` to achieve high coverage without requiring a live backend, ensuring fast and reliable CI runs.

##### Integration Testing
* **End-to-End Review Flow:** Verified the full cycle of submitting a recipe review and seeing it appear in real-time for other users.
* **Inventory Update Cycle:** Validated that receipt scanning correctly triggers inventory updates and subsequently affects recipe suggestions.

##### Known Bugs & Issues
1. **Mock Type Inconsistency:** Occasional `subtype_of_sealed_class` warnings in generated Firestore mocks require manual suppression.
2. **Flaky Widget Finders:** Some widget tests occasionally fail in headless environments due to specific timing in animation transitions.

#### AI Prompts
- **UI/UX Improvements:** "Act as a Flutter UI/UX expert. I want to refactor the `IntelligentRecipeFinderScreen` and `RecipeDetailScreen` to use a modern, visually appealing design system. The app uses a dark theme with a primary accent color. Please refactor the code to implement the following changes: 1. Use rounded image cards for recipes with better aspect ratio handling. 2. Add a "USE FIRST" badge to recipes that use expiring ingredients. 3. Improve the overall visual hierarchy and spacing. 4. Maintain the existing functionality and data flow. 5. Provide the complete refactored code for both screens." 

- **Changing product_names in the recipe list:** "Act as a Flutter developer. I want to refactor the `IntelligentRecipeFinderScreen` to display the product names in the recipe list. Please refactor the code to implement the following changes: 1. Display the product names in the recipe list. 2. Maintain the existing functionality and data flow. 3. Provide the complete refactored code for the screen." 

- **Community Recipe Reviews Implementation:** "Act as a Flutter developer. I want to implement the 'Community Recipe Reviews' feature. Please refactor the code to implement the following changes: 1. Refactor the `RecipeDetailScreen` to be a stateful widget. 2. Allow users to rate recipes (1-5 stars) and leave comments, making comments optional and supporting half-star ratings. 3. Use a StreamBuilder to load community reviews from Firestore in real-time. 4. Write unit, widget, and integration tests to ensure code quality. 5. Fix the `BottomNavigationBar` layout to properly dock the Scan button and prevent the camera from starting automatically in the background. 6. Provide the complete refactored code and run the tests."

- **Community Recipe Reviews PR Corrections:** "Act as a Flutter developer. I need to address PR feedback on the 'Community Recipe Reviews' feature. Please implement the following corrections: 1. Update the Firestore service to enforce a single review per user, updating the existing review if they submit again. 2. Improve privacy by using the user's `displayName` or 'Anonymous Cook' instead of their email prefix. 3. Make the star-rating tap threshold dynamic based on the icon size instead of hard-coding 10px. 4. Improve performance on the `RecipeDetailScreen` by rendering the list of reviews using `ListView.builder` instead of an eager mapping. 5. Improve accessibility by wrapping the `GestureDetector` of the main scan button with `InkWell` and `Semantics`. 6. Display the average rating on the recipe cards inside the `IntelligentRecipeFinderScreen`."

- **Test Coverage and Linting Fixes:** "Act as a Flutter developer and testing expert. Help me reach 60% code coverage. 1. Identify untested logic in `InventoryService` and `FoodDetailScreen`. 2. Generate widget tests for these screens using `mocktail` for dependency injection. 3. Help me resolve `subtype_of_sealed_class` linting warnings in Firestore mocks by adding appropriate `@proxy` or `// ignore` annotations. 4. Ensure all tests pass and coverage is correctly reported by `scripts/coverage.sh`."

- **Guest Count Implementation:** "Act as a Flutter developer. I want to implement the 'Amount of people on the meal' feature. Please refactor the `IntelligentRecipeFinderScreen` to include a guest count selector (1-10 people). The logic should dynamically update the ingredient availability status: if the available quantity in the inventory is less than the required amount (original amount * guest count), mark it as 'Low Quantity' with an orange badge; otherwise, mark it as 'Available' with a green badge. Ensure the UI updates instantly when the guest count changes."

- **Theme Implementation (Light/Dark Mode):** "Act as a Flutter developer. I want to implement a dynamic theme switching system (Light/Dark mode). 1. Create a `ThemeProvider` using `ChangeNotifier` to manage the theme state. 2. Define a modern `ThemeData` for both modes, using a primary deep teal color and consistent spacing. 3. Update the `main.dart` to use the `ThemeProvider`. 4. Add a theme toggle in the `PreferencesScreen`. 5. Ensure all custom widgets (like recipe cards and badges) adapt their colors and shadows based on the active theme."

- **OCR Scanning Optimization:** "Act as a Flutter developer and Computer Vision expert. I want to optimize the receipt scanning flow in `ScanReceiptScreen`. 1. Refactor the scanner to use the `google_ml_kit` for text recognition. 2. Implement a filtering algorithm to extract only product names and prices from the raw OCR text, ignoring headers, dates, and tax information. 3. Optimize the camera viewfinder for better focus and contrast to improve accuracy in low-light conditions. 4. Ensure the results are correctly mapped to the `ScannedItem` model and displayed for user confirmation."

### Sprint 3

### Sprint 4

### Final Release

## Quality Assurance

To maintain a consistent development environment and high code quality, we follow strict engineering standards and leverage automated infrastructure.

### Engineering Standards
- **Style Guide:** We follow the [Official Dart Style Guide](https://dart.dev/guides/language/effective-dart/style) and our own **[Team Style Guide](docs/STYLE_GUIDE.md)** for project-specific patterns.
- **Enforcement:** Code standards are enforced via `analysis_options.yaml` and verified by `flutter analyze` in our CI pipeline.
- **Architecture:** We follow a **Layered Architecture** (Presentation, Business Logic, Data Access) to ensure modularity and testability.
- **Contribution:** All team members must follow the rules defined in [CONTRIBUTING.md](CONTRIBUTING.md), including pair programming and the Definition of Done.
- **Setup:** Follow the "zero-to-code" guide in [SETUP.md](SETUP.md) for local environment initialization.

### Automation & Development Tools

To simplify development and maintain high code quality, we have implemented several automation scripts:

- **Deep Clean & Setup:** `scripts/clean_up.sh`
  - Resets the project state by running `flutter clean`, removing derived folders (e.g., `.dart_tool`, `ios/Pods`), and re-fetching dependencies. Useful for resolving build inconsistencies.
- **Test Coverage Reporting:** `scripts/coverage.sh`
  - Runs all tests with coverage enabled and generates a detailed HTML report in `coverage/html/index.html`.
- **Pre-commit Hooks:** Managed via `.pre-commit-config.yaml` and `scripts/setup-hooks.sh`
  - Automatically runs formatting, analysis, and tests before every commit to ensure no broken code is pushed.

### CI/CD Pipeline (GitHub Actions)

We have split our CI/CD pipelines into specialized workflows for better clarity and performance:

1. **CI Pipeline (`.github/workflows/ci.yml`):**
   - Triggered on push to any branch and all Pull Requests.
   - Performs formatting, linting, and automated unit/integration tests with coverage.
   - Executes **SonarQube Scan** to ensure code quality standards.
   - Runs **Security Audit** (`dep_audit`).

2. **Build Pipeline (`.github/workflows/main.yml`):**
   - Triggered on push to `main` and Pull Requests.
   - Generates release APKs for distribution.

3. **Release Pipeline (`.github/workflows/release.yml`):**
   - Triggered on push to `main`.
   - Automatically generates version tags and creates a GitHub Release with changelogs.

### Static Analysis (SonarQube)

To maintain the highest engineering and code quality standards, we use SonarQube for static analysis. This helps us identify code smells, vulnerabilities, and maintain a high level of technical debt control.

- **Local Analysis:** Automated scripts are provided to start the infrastructure and run scans locally. Detailed instructions are available in [SETUP.md](SETUP.md).
- **Automation:** The analysis is also part of our CI pipeline, ensuring every Pull Request meets our quality threshold before merging.

*Tip: After starting the services, the local dashboard is available at http://localhost:9000.*
