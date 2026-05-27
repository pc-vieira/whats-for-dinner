"""
Generates a labeled training dataset for the receipt‑line classifier.

Produces realistic receipt output: multi‑word product names with prices,
branded items, department headers, and diverse noise/metadata patterns.

Output:  receipt_train.csv with columns text,label (1=food, 0=noise)
"""

import csv
import os
import random
import string

random.seed(42)

FOOD_KEYWORDS = {
    "milk", "cheese", "cheddar", "mozzarella", "parmesan", "butter",
    "cream", "yogurt", "yoghurt", "iogurte", "whey", "quark", "kefir",
    "leite", "queijo", "manteiga", "nata", "egg", "eggs",
    "chicken", "beef", "pork", "lamb", "turkey", "bacon",
    "sausage", "ham", "steak", "mince", "veal", "frango",
    "carne", "presunto", "linguica", "salsicha",
    "salmon", "tuna", "cod", "shrimp", "prawn", "fish",
    "tilapia", "sardine", "anchovy", "atum", "bacalhau",
    "salmao", "camarao",
    "apple", "banana", "orange", "grape", "tomato", "lettuce",
    "spinach", "broccoli", "carrot", "onion", "garlic", "potato",
    "pepper", "cucumber", "avocado", "lemon", "lime", "grapefruit",
    "strawberry", "blueberry", "raspberry", "blackberry", "kiwi",
    "watermelon", "melon", "pear", "plum", "cherry", "peach", "mango",
    "pineapple", "maca", "tomate", "alface", "cebola", "batata",
    "cenoura", "limao", "fruta", "legume", "verdura",
    "bread", "roll", "bun", "croissant", "baguette", "cake",
    "muffin", "pastry", "pao", "bolo", "torrada",
    "juice", "water", "soda", "cola", "beer", "wine", "coffee",
    "tea", "agua", "cerveja", "vinho", "cafe", "cha", "sumo",
    "refrigerante",
    "frozen", "ice cream", "pizza", "gelado", "congelado",
    "chips", "chip", "crisp", "biscuit", "cookie", "chocolate", "candy",
    "sweets", "nuts", "popcorn", "cracker", "crackers", "bolachas",
    "rice", "pasta", "flour", "sugar", "salt", "oil", "vinegar",
    "sauce", "ketchup", "mustard", "arroz", "massa", "farinha",
    "acucar", "sal", "azeite", "molho", "feijao", "lentilhas", "grao",
}

NOISE_WORDS = {
    "address", "name", "item", "items", "article", "artigos",
    "description", "qty", "quantity", "price", "unit", "code", "sku",
    "product", "total", "subtotal", "tax", "vat", "iva", "change",
    "cash", "card", "receipt", "invoice", "fatura", "recibo", "talao",
    "thank", "thanks", "obrigado", "date", "data", "time",
    "hora", "phone", "telefone", "tel", "email", "page", "register",
    "terminal", "cashier", "clerk", "server", "table", "order", "check",
    "opened", "closed", "weight", "peso", "lote", "batch", "save",
    "saved", "special", "sale", "promo", "free", "offer", "coupon",
    "discount", "desconto", "promocao", "oferta",
    "signature", "manager", "employee", "funcionario", "cliente",
    "loyalty", "points", "pontos", "store", "market", "shop",
    "pharmacy", "restaurant", "diner", "grill", "bistro", "super",
    "supermarket", "loja", "nome", "morada",
    "the", "exp", "ref", "seq", "term", "auth", "eps", "sequence",
    "purchase", "result", "results",
    "green", "red", "blue", "white", "black", "yellow", "purple",
    "pink", "brown", "grey", "gray", "gold", "silver",
    "status", "location", "signature",
}

BRANDS = [
    "Natura", "Compaal", "Danone", "Parmalat", "Milbona", "President",
    "Pingo Doce", "Continente", "Lidl", "Auchan",
]

DESCRIPTORS = [
    "Organic", "Fresh", "Whole", "Semi-skimmed", "Skimmed",
    "Free-range", "Artisanal", "Sliced", "Smoked", "Cured",
    "Matured", "Light", "Low-fat", "Natural", "Traditional",
]

UNITS = ["1.5L", "500g", "200g", "1L", "6pk", "12pk", "250g", "750ml", "330ml"]

SIZE_PREFIXES = [
    "Large", "Small", "Medium", "Extra Large", "Jumbo", "Mini",
    "Family Size", "Regular", "King Size",
]

def char_swap(word):
    if len(word) < 2:
        return word
    i = random.randint(0, len(word) - 2)
    chars = list(word)
    chars[i], chars[i + 1] = chars[i + 1], chars[i]
    return "".join(chars)

def char_delete(word):
    if len(word) <= 2:
        return word
    i = random.randint(0, len(word) - 1)
    return word[:i] + word[i + 1:]

def char_insert(word):
    if not word:
        return word
    i = random.randint(0, len(word))
    c = random.choice(string.ascii_lowercase)
    return word[:i] + c + word[i:]

def ocr_corrupt(text, rate=0.15):
    tokens = text.split()
    result = []
    for token in tokens:
        if len(token) >= 3 and random.random() < rate:
            op = random.choice([char_swap, char_delete, char_insert])
            token = op(token)
        result.append(token)
    return " ".join(result)

def generate():
    rows = []

    # 1. Single food words (x5 for weight)
    for kw in FOOD_KEYWORDS:
        for _ in range(5):
            rows.append((kw.title(), 1))

    # 2. Single noise words (x5)
    for nw in NOISE_WORDS:
        if len(nw) >= 2:
            for _ in range(5):
                rows.append((nw.title(), 0))

    # 3. Multi-word food: "Descriptor + Product"
    for kw in sorted(FOOD_KEYWORDS):
        d = random.choice(DESCRIPTORS)
        rows.append((f"{d} {kw.title()}", 1))

    # 4. Multi-word food: "Brand + Product"
    for kw in sorted(FOOD_KEYWORDS):
        b = random.choice(BRANDS)
        rows.append((f"{b} {kw.title()}", 1))

    # 5. Product + unit
    for kw in sorted(FOOD_KEYWORDS):
        u = random.choice(UNITS)
        rows.append((f"{kw.title()} {u}", 1))
        rows.append((f"{random.choice(DESCRIPTORS)} {kw.title()} {u}", 1))

    # 6. Product with trailing price (two tokens)
    for kw in sorted(FOOD_KEYWORDS):
        price = f"{random.uniform(0.5, 15):.2f}"
        rows.append((f"{kw.title()} {price}", 1))
        d = random.choice(DESCRIPTORS)
        rows.append((f"{d} {kw.title()} {price}", 1))

    # 7. Quantity prefix: "2x Milk", "3 x Bread"
    for kw in sorted(FOOD_KEYWORDS):
        q = random.choice(["1", "2", "3", "6"])
        rows.append((f"{q}x {kw.title()}", 1))
        rows.append((f"{q} x {kw.title()}", 1))

    # 8. Quantity with price
    for kw in sorted(FOOD_KEYWORDS):
        q = random.choice(["1", "2"])
        p = f"{random.uniform(0.5, 15):.2f}"
        rows.append((f"{q}x {kw.title()} {p}", 1))

    # 9. Brand + Descriptor + Product
    for kw in random.sample(sorted(FOOD_KEYWORDS), min(50, len(FOOD_KEYWORDS))):
        b = random.choice(BRANDS)
        d = random.choice(DESCRIPTORS)
        rows.append((f"{b} {d} {kw.title()}", 1))

    # 10. Size-prefixed products: "Large Eggs", "Jumbo Shrimp", "Mini Muffin"
    for kw in sorted(FOOD_KEYWORDS):
        s = random.choice(SIZE_PREFIXES)
        rows.append((f"{s} {kw.title()}", 1))

    # 11. Department headers (noise)
    departments = [
        "Lacticinios", "Talho", "Peixaria", "Padaria", "Pastelaria",
        "Mercearia", "Bebidas", "Congelados", "Higiene", "Frutas",
        "Legumes", "Verduras", "Horta", "DAIRY", "PRODUCE", "MEAT",
        "BAKERY", "FROZEN", "BEVERAGES", "SNACKS", "DELI",
    ]
    for d in departments:
        for _ in range(3):
            rows.append((d, 0))
        rows.append((d.upper(), 0))
        rows.append((d.lower(), 0))

    # 11. Realistic store names
    stores = [
        "Continente", "Pingo Doce", "Lidl Portugal", "Aldi", "Auchan",
        "Walmart", "Target", "Costco", "Tesco", "Sainsbury",
        "Whole Foods", "Trader Joe", "Carrefour", "E Leclerc",
    ]
    for s in stores:
        rows.append((s, 0))
        rows.append((s + " #" + str(random.randint(100, 9999)), 0))

    # 12. Address lines
    streets = ["Rua das Flores", "Av da Liberdade", "Rua do Alecrim",
               "Main Street", "Oak Avenue", "Elm Road", "First Avenue"]
    for s in streets:
        n = str(random.randint(1, 9999))
        rows.append((f"{s} {n}", 0))
        city = random.choice(["Lisboa", "Porto", "Coimbra", "Toronto", "New York"])
        rows.append((f"{s} {n}, {city}", 0))

    # 13. Payment / total lines
    totals = [
        f"TOTAL {random.uniform(5, 100):.2f}",
        f"Total {random.uniform(5, 100):.2f}",
        "VISA CREDIT", "MASTERCARD", "MB WAY", "MULTIBANCO",
        f"CASH {random.uniform(5, 100):.2f}",
        f"CHANGE {random.uniform(0, 10):.2f}",
        "Card", "Cash",
        f"VAT {random.uniform(0.5, 15):.2f}",
        f"IVA {random.uniform(0.5, 15):.2f}",
    ]
    for t in totals:
        for _ in range(3):
            rows.append((t, 0))

    # 14. Receipt metadata
    meta = [
        f"NIF {random.randint(100000000, 999999999)}",
        f"CAE {random.randint(10000, 99999)}",
        f"Data: {random.choice(['19/05/2026', '20/05/2026', '21/05/2026'])}",
        f"Hora: {random.choice(['10:30', '14:45', '18:20'])}",
        f"Items: {random.randint(3, 30)}",
        f"Page 1 of 1",
        "FATURA", "RECIBO", "TALAO",
    ]
    for m in meta:
        for _ in range(3):
            rows.append((m, 0))

    # 15. Phone numbers
    phones = ["912345678", "961111111", "2175551234", "+351 912 345 678"]
    for p in phones:
        rows.append((p, 0))
        rows.append((f"Tel: {p}", 0))
        rows.append((f"Telefone: {p}", 0))

    # 16. Weight / measurement lines
    for _ in range(30):
        w = f"{random.uniform(0.1, 5):.3f}"
        rows.append((f"{w} kg", 0))
        rows.append((f"{w}kg", 0))
        rows.append((f"{random.randint(100, 999)}g", 0))

    # 17. Barcode / reference lines
    for _ in range(50):
        rows.append((str(random.randint(1000000, 9999999)), 0))
        rows.append((f"#{random.randint(100, 9999)}", 0))

    # 18. Pure price lines
    for _ in range(30):
        rows.append((f"{random.uniform(0.5, 50):.2f}", 0))
        rows.append((f"€{random.uniform(0.5, 50):.2f}", 0))
        rows.append((f"${random.uniform(0.5, 50):.2f}", 0))

    # 19. Cashier / server names
    cashiers = ["H, Stephie", "H.stephie", "H. Stephie", "J, Smith",
                "M, Santos", "A. Maria", "P, Silva"]
    for c in cashiers:
        for _ in range(5):
            rows.append((c, 0))

    # 20. Terminal / auth refs
    term_lines = ["Term=001 lc-cc", "Tern=001", "Ic=cc",
                  "Auth #140", "pmref/seq #140", "Eps Sequence",
                  "Exp Data **/**", "#465 S Arroyo"]
    for t in term_lines:
        for _ in range(5):
            rows.append((t, 0))

    # 21. Promotional text
    promos = [
        "Save 1.50", "You saved 3.00", "Poupe 2.00",
        "Leve 3 Pague 2", "Promocao", "Oferta",
        "Discount 10%", "Coupon -1.00",
    ]
    for p in promos:
        for _ in range(5):
            rows.append((p, 0))

    # 22. Legal / boilerplate
    legal = [
        "Obrigado pela preferencia", "Volte sempre",
        "Conserve a fatura", "IVA incluido",
        "Nao aceitamos troca",
    ]
    for l in legal:
        for _ in range(5):
            rows.append((l, 0))

    # 23. Separators
    seps = ["---", "****", "====", "----", "________"]
    for s in seps:
        for _ in range(5):
            rows.append((s, 0))

    # 24. Non-food products
    nonfood = [
        "Soap", "Shampoo", "Detergent", "Toothpaste",
        "Paper Towels", "Toilet Paper", "Baby Wipes",
        "Shaving Cream", "Deodorant", "Dish Soap",
        "Laundry Detergent", "Fabric Softener",
        "Aluminum Foil", "Plastic Wrap", "Trash Bags",
        "Cat Food 2kg", "Dog Food 5kg",
        "Bleach", "Glass Cleaner",
        "Hand Sanitizer", "Matches",
        "Sabonete", "Detergente", "Champu", "Fralda",
    ]
    for n in nonfood:
        for _ in range(3):
            rows.append((n, 0))

    # 25. OCR-corrupted food words
    for kw in random.sample(sorted(FOOD_KEYWORDS), min(40, len(FOOD_KEYWORDS))):
        for _ in range(3):
            corrupted = ocr_corrupt(kw)
            if corrupted.lower() != kw.lower():
                rows.append((corrupted.title(), 1))

    # 26. OCR-corrupted noise words
    for nw in random.sample(sorted(NOISE_WORDS), min(30, len(NOISE_WORDS))):
        if len(nw) >= 3:
            for _ in range(3):
                corrupted = ocr_corrupt(nw)
                if corrupted.lower() != nw.lower():
                    rows.append((corrupted.title(), 0))

    # 27. Additional TOTAL variants (the TFLite model struggled with "TOTAL 29.73")
    for _ in range(50):
        total = random.uniform(5, 200)
        rows.append((f"TOTAL {total:.2f}", 0))
        rows.append((f"Total {total:.2f}", 0))
        rows.append((f"TOTAL €{total:.2f}", 0))
        rows.append((f"TOTAL ${total:.2f}", 0))
        rows.append((f"Total: {total:.2f}", 0))
        rows.append((f"TOTAL: {total:.2f}", 0))
        rows.append((f"TOTAL DUE {total:.2f}", 0))

    # 28. More NIF/CAE/doc code variants  
    for _ in range(30):
        nif = random.randint(100000000, 999999999)
        cae = random.randint(10000, 99999)
        rows.append((f"NIF {nif}", 0))
        rows.append((f"NIF: {nif}", 0))
        rows.append((f"CAE {cae}", 0))
        rows.append((f"CAE: {cae}", 0))
        rows.append((f"NIF{nif}", 0))
        rows.append((f"CAE{cae}", 0))
        rows.append((f"Doc {random.randint(100000, 999999)}", 0))
        rows.append((f"Documento {random.randint(100000, 999999)}", 0))
        rows.append((f"CC {random.randint(10000000, 99999999)}", 0))

    # 29. Receipt footer / status lines
    footer_lines = [
        "Status:", "Status: Pending", "Status: Approved",
        "Signature:", "Name:", "Store:", "Store Name:",
        "Location:", "Address:", "Address: ",
        "Opened:", "Closed:", "Opening:", "Closing:",
        "Server:", "Table:", "Order:",
    ]
    for f in footer_lines:
        for _ in range(5):
            rows.append((f, 0))

    # 30. More diverse payment / card lines
    for _ in range(30):
        rows.append((f"VISA {random.uniform(5, 100):.2f}", 0))
        rows.append((f"MASTERCARD {random.uniform(5, 100):.2f}", 0))
        rows.append((f"VISA Credit {random.uniform(5, 100):.2f}", 0))
        rows.append((f"MC {random.uniform(5, 100):.2f}", 0))
        rows.append((f"Debit {random.uniform(5, 100):.2f}", 0))
        rows.append((f"Debito {random.uniform(5, 100):.2f}", 0))
        rows.append((f"Credit {random.uniform(5, 100):.2f}", 0))
        rows.append((f"Credito {random.uniform(5, 100):.2f}", 0))

    # 31. Cash / change / tendered lines
    for _ in range(20):
        amt1 = random.uniform(10, 100)
        amt2 = random.uniform(0, 10)
        rows.append((f"Cash Tendered {amt1:.2f}", 0))
        rows.append((f"Amount Tendered {amt1:.2f}", 0))
        rows.append((f"Change Due {amt2:.2f}", 0))
        rows.append((f"Change {amt2:.2f}", 0))

    # 32. Multi-word OCR variants
    multi_word_rows = [r for r in rows if " " in r[0] and r[0].isascii()]
    for _ in range(300):
        if not multi_word_rows:
            break
        text, label = random.choice(multi_word_rows)
        corrupted = ocr_corrupt(text)
        if corrupted != text:
            rows.append((corrupted, label))

    # 28. Balance classes
    pos = [r for r in rows if r[1] == 1]
    neg = [r for r in rows if r[1] == 0]
    while len(pos) < len(neg) * 0.9:
        pos.append(random.choice(pos))
    while len(neg) < len(pos) * 0.9:
        neg.append(random.choice(neg))
    rows = pos + neg
    random.shuffle(rows)

    return rows


if __name__ == "__main__":
    data = generate()
    os.makedirs(os.path.dirname(__file__) or ".", exist_ok=True)
    path = os.path.join(os.path.dirname(__file__) or ".", "receipt_train.csv")
    with open(path, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["text", "label"])
        for text, label in data:
            writer.writerow([text, "1" if label else "0"])
    print(f"Wrote {len(data)} lines to {path}")
    pos_count = sum(1 for _, l in data if l == 1)
    neg_count = sum(1 for _, l in data if l == 0)
    print(f"  Food: {pos_count}  Noise: {neg_count}  Ratio: {pos_count/neg_count:.2f}")
