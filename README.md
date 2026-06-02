<!-- Template file for README.md for LEIC-ES-2025-26 -->

# _"What's for dinner?"_ Development Report

Welcome to the documentation of _"What's for dinner?"_!

This Software Development Report, tailored for LEIC-ES-2025-26, provides comprehensive details about _"What's for dinner?"_, starting from an high-level vision and going into low-level implementation decisions. 

It is organised by the following activities: 

* [Business modeling](#Business-Modelling) 
  * [Product Vision](#Product-Vision)
  * [Business Value](#Business-Value)
  * [Features and Assumptions](#Features-and-Assumptions)
* [Pitch](#Pitch)
* [Requirements](docs/REQUIREMENTS.md)
* [Architecture and Design](docs/ARCHITECTURE.md)
* [Quality Assurance](docs/QUALITY_ASSURANCE.md)
* [Project management](docs/PROJECT_MANAGEMENT.md)
  * [Sprint 0](docs/PROJECT_MANAGEMENT.md#Sprint-0)
  * [Sprint 1](docs/PROJECT_MANAGEMENT.md#Sprint-1)
  * [Sprint 2](docs/PROJECT_MANAGEMENT.md#Sprint-2)
  * [Sprint 3](docs/PROJECT_MANAGEMENT.md#Sprint-3)
  * [Final Release](docs/PROJECT_MANAGEMENT.md#Final-Release)
  * [Pitch Slide](docs/pitch_slide.png)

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

For families and individuals looking to optimize their food management and who are too busy to monitor the food they still have at home, 'What's for dinner?' is a smart inventory and nutrition management mobile application. Unlike manual logging or static shopping lists, our product automates stock control through scanning and AI. In this way, food waste is combated and the daily 'What's for dinner?' decision is simplified based on what the user actually has at home.

### Business Value

Globally, 30% of all food produced is wasted. Families don't know what they have in their pantry, and they don't know what's about to expire.

_"What's for dinner?"_ closes the loop between grocery shopping, cooking, and inventory management:

1. **Scan** — a receipt or barcode instantly populates the digital pantry. No manual data entry.
2. **Cook** — the recipe finder suggests meals from what you already have, prioritizing items near expiry. Missing ingredients are highlighted and auto-added to the shopping list.
3. **Shop** — the shopping list contains exactly what you need, with quantities computed from the gap between current stock and your defined thresholds.

This saves users time (no more manual pantry checks), money (buy only what's missing), and reduces food waste (expiry alerts prevent forgotten items from spoiling). Unlike recipe apps or manual inventory managers, everything is combined in one application across three languages (PT, EN, UK).

### Features and Assumptions

- **Feature "Smart Inventory Management":** A digital pantry that tracks food items currently in stock, categorized by storage type.
- **Feature "Barcode & OCR Scanning":** Automated data entry using the device's camera to scan barcodes or read grocery receipts to update stock levels instantly.
- **Feature "Expiration Date Tracking":** A monitoring system that logs expiration dates and sends push notifications to users before products expire.
- **Feature "Intelligent Recipe Finder":** A search engine that suggests meals based on avaliable ingredients, prioritizing items that are close to their expiration date.
- **Feature "Missing Ingredient Analysis":** A comparison tool that checks chosen recipes against current inventory and highlights exactly what the user needs to buy.
- **Feature "Automated Shopping List":** A dynamic list that automatically adds products when they are marked as "out of stock" or reach a minimum quantity threshold.
- **Feature "Calorie & Nutrition Tracker":** This feature was evaluated and omitted from the final release as it does not align with core product goals; it will not be part of the application.
- **Feature "Quantity Monitor":** A real-time counter for individual items that updates as the user logs theis consumption
- **Feature "Community Recipe Reviews":** A feedback system allowing users to rate recipes (1-5 stars) and leave comments regarding taste, difficulty, or potential ingredient substitutions.
- **Feature "Alergie Safe Recipe Finder":** A tool that checks if the chosen recipes contain any of the allergens defined by the user and hides the ones that do.
- **Feature "Amount of people on the meal":** Allows the user to specify how many people will attend the meal so the program can make appropriate suggestions based on the available food and the type of meal.

---

## Pitch

> Good afternoon. We are team 1, class 9, and we created "What's for dinner?", an app that fights food waste with smart pantry management.
>
> Did you know that worldwide 30% of all food produced is wasted? Families don't know what they have at home, let alone what's about to expire.
>
> That's where our app comes in as the solution. Simply photograph a grocery receipt or a barcode to automatically add items to your pantry. Thanks to a robust recipe search engine, "What's for dinner?" suggests recipes from your digital pantry, prioritizing items near their expiration date and adjusting quantities for any number of guests. Missing items are automatically added to the shopping list, making grocery trips easier too! Unlike recipe apps or manual inventory managers, everything is combined in our application, which comes in 3 languages (PT, EN, UK).
>
> If you cook at home and want to waste less, save more, and simplify meal planning, join "What's for dinner?" today! Because the answer to "What's for dinner?" should be simple.

![Pitch Slide](docs/pitch_slide.png)

---

## Requirements

Detailed functional and non-functional requirements, including user stories, mockups, acceptance tests, domain model, and user research interviews, can be found in the **[Requirements Document](docs/REQUIREMENTS.md)**.

## Architecture and Design

Information about the system's logical architecture, physical deployment, and the functional prototype is available in the **[Architecture and Design Document](docs/ARCHITECTURE.md)**.

## Quality Assurance

Details regarding our engineering standards, automation tools, CI/CD pipelines, and static analysis processes are documented in the **[Quality Assurance Document](docs/QUALITY_ASSURANCE.md)**.

## Project Management

A complete record of our backlog management, release history, and detailed sprint logs (including retrospectives and AI prompts) is maintained in the **[Project Management Document](docs/PROJECT_MANAGEMENT.md)**.

---
