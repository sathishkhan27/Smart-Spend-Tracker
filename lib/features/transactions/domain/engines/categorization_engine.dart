import '../category.dart';
import '../transaction.dart';
import '../transaction_enums.dart';

class CategorizationResult {
  const CategorizationResult(this.category, this.subcategory, this.confidence, {this.needsReview = false, this.matchedBy = ''});
  final CategoryDef category;
  final String? subcategory;
  final double confidence;
  final bool needsReview;
  final String matchedBy;
}

class CategorizationInput {
  const CategorizationInput({
    required this.direction,
    required this.type,
    required this.paymentMode,
    this.merchant,
    this.counterparty,
    this.narration = '',
    this.upiId,
  });
  final TxDirection direction;
  final TxType type;
  final PaymentMode paymentMode;
  final String? merchant;
  final String? counterparty;
  final String narration;
  final String? upiId;
}

/// Deterministic, rule-based categorizer. Learns from user corrections via
/// [merchantMappings] (normalized merchant key → category id[/subcategory]).
class CategorizationEngine {
  CategorizationEngine({Map<String, String>? merchantMappings}) : merchantMappings = {...?merchantMappings};

  final Map<String, String> merchantMappings;

  static String merchantKey(String? name) =>
      (name ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  void learn(String merchant, String categoryId, {String? subcategory}) {
    final key = merchantKey(merchant);
    if (key.isEmpty) return;
    merchantMappings[key] = subcategory == null ? categoryId : '$categoryId/$subcategory';
  }

  /// keyword → (category, subcategory)
  static final List<(RegExp, CategoryDef, String?)> _rules = [
    // Income first: "NACH"/"ACH" also appear in EMI auto-debits, so dividend
    // credits must be claimed before the Loan EMI rule below.
    (_r(r'dividend|\bdiv\b|\bint\.? div|\bfin(?:al)? div|nach[\s\-:]*cr|n?ach[\s\-:]*credit|\be?ach[\s\-:]*cr?\b|\bach\s*/|\bn?ach\b'), Categories.investmentReturns, 'Dividend'),
    // Specific shops before the broad Food / Shopping / Fuel rules below
    // ("Prestige kitchen appliances" isn't a restaurant; "HP Gas" isn't petrol).
    (_r(r'\blpg\b|indane|bharat ?gas|hp ?gas|cooking gas|gas ?(?:cylinder|booking|agency|bill|refill)|piped (?:natural )?gas|mahanagar gas|indraprastha gas|\bigl\b|adani (?:total )?gas|gail gas|gujarat gas|torrent gas'),
        Categories.gas, 'Cooking gas'),
    (_r(r'applianc|refrigerator|\bfridge|washing machine|microwave|\bmixer|\bgrinder|water purifier|aquaguard|kent ro|\bro service|geyser|water heater|vacuum cleaner|air cooler|air conditioner|\bifb\b|whirlpool|voltas|daikin|blue ?star|prestige|preethi|butterfly|bajaj electricals|pigeon|godrej appliances|chimney|induction'),
        Categories.homeAppliances, 'Home appliances'),
    (_r(r'electronics?|electricals?|croma|reliance digital|vijay sales|poorvika|sangeetha mobiles|lot mobiles|mobile ?(?:shop|store|world|point)|apple store|imagine store|samsung|\bmi store|xiaomi|oneplus|\bboat\b|laptop|\bdell\b|lenovo|headphone|earphone|charger|havells|anchor|polycab|finolex|\bwires?\b|\bled\b|\bbulbs?\b|electric shop|computers?'),
        Categories.electronics, 'Electrical & electronics'),
    (_r(r'\b(?:tea|chai|coffee)\b|chaayos|starbucks|cafe coffee day|\bccd\b|third wave|blue tokai|tea ?(?:stall|shop|point|house)|filter coffee'), Categories.teaCoffee, 'Tea & coffee'),
    (_r(r'swiggy|zomato|domino|pizza|kfc|mcdonald|burger|restaurant|cafe|eatsure|dining|biryani|bakery'), Categories.food, 'Restaurants'),
    // Local eateries named on card / UPI spends ("KAUSHI FOODS", "Juice", "Sri Krishna Sweets").
    (_r(r'foods?\b|juice|sweets|snacks|bhava?n\b|bhawan|kitchen|dhaba|tiffin|canteen|\bmess\b|ice ?cream|eatery|caterers?'), Categories.food, 'Restaurants'),
    // Meat / fish shops after Food, so "KFC" or "chicken biryani" stay restaurants.
    (_r(r'chicken|mutton|\bmeat|\bfish|sea ?food|licious|freshtohome|fresh to home|poultry|butcher|\beggs?\b|non[\s-]?veg|prawns?|\bcrabs?\b'), Categories.nonVeg, 'Meat & fish'),
    (_r(r'vegetables?|veggies|sabzi|sabji|\bfruits?\b|fruit ?(?:shop|stall|mart)|farm ?fresh|uzhavar|koyambedu|\bkisan\b|green ?grocer'), Categories.vegetables, 'Vegetables & fruits'),
    (_r(r'bigbasket|blinkit|zepto|instamart|grofers|dmart|reliance fresh|more retail|jiomart|supermarket|grocer|kirana|nature.?s basket|spencer'), Categories.groceries, 'Groceries'),
    (_r(r'amazon(?!\s*pay)|amazon\s*pay\s*india|flipkart|myntra|ajio|meesho|nykaa|tata ?cliq|decathlon|ikea|lifestyle|shoppers stop|westside|mall|store|mart\b'), Categories.shopping, 'Online shopping'),
    (_r(r'uber|ola\b|olacabs|rapido|metro|irctc|redbus|namma yatri|bmtc|best bus|toll|fastag|parking'), Categories.transportation, 'Commute'),
    (_r(r'petrol|diesel|fuel|hpcl|bpcl|iocl|indian ?oil|bharat petroleum|hindustan petroleum|shell|nayara'), Categories.fuel, 'Fuel'),
    (_r(r'\brent\b|house rent|nobroker|rentpay|landlord'), Categories.rent, 'House rent'),
    (_r(r'maintenance|society|apartment|plumber|electrician|urban ?company|housejoy'), Categories.houseMaintenance, 'Maintenance'),
    (_r(r'electricity|bescom|tneb|tangedco|msedcl|bses|tata power|adani electricity|cesc|power bill|torrent power|kseb'), Categories.electricity, 'Electricity'),
    (_r(r'water bill|water board|jal board|bwssb|cmwssb'), Categories.water, 'Water'),
    // TV / DTH before Mobile, so "Airtel DTH" isn't a phone recharge; Tata Play Fiber stays Internet.
    (_r(r'tata ?play(?!\s*fiber)|tata ?sky|dish ?tv|\bd2h\b|sun direct|airtel (?:dth|digital tv)|\bdth\b'), Categories.subscription, 'TV / DTH'),
    (_r(r'recharge|prepaid|postpaid|airtel|jio|vodafone|\bvi\b|bsnl'), Categories.mobile, 'Mobile'),
    (_r(r'broadband|fibernet|act fiber|hathway|internet|excitel|tata play fiber|wifi'), Categories.internet, 'Broadband'),
    (_r(r'hospital|clinic|apollo|fortis|manipal|diagnostic|lab|\bdr\. |doctor|dental|health|practo'), Categories.healthcare, 'Medical'),
    (_r(r'pharma|pharmacy|medical store|medicals?\b|1mg|pharmeasy|netmeds|medplus|chemist|medicine|drug ?house'), Categories.medicines, 'Pharmacy'),
    (_r(r'school|college|university|tuition|udemy|coursera|byju|unacademy|fees|education|exam'), Categories.education, 'Education'),
    (_r(r'netflix|hotstar|spotify|prime video|youtube premium|apple\.com|icloud|google one|zee5|sonyliv|jiocinema|subscription|renewal|chatgpt|openai|adobe|microsoft 365'), Categories.subscription, 'Digital subscription'),
    (_r(r'bookmyshow|pvr|inox|cinema|movie|gaming|steam|playstation|concert|wonderla'), Categories.entertainment, 'Movies & events'),
    (_r(r'makemytrip|goibibo|cleartrip|yatra|indigo|air india|vistara|spicejet|akasa|airline|airport|ixigo|easemytrip'), Categories.travel, 'Flights & trips'),
    (_r(r'oyo|hotel|resort|airbnb|treebo|fabhotel|taj|marriott|hyatt|booking\.com|agoda'), Categories.hotel, 'Stay'),
    (_r(r'\blic\b|insurance|policybazaar|premium|hdfc life|icici pru|star health|acko|digit insurance|max life|bajaj allianz'), Categories.insurance, 'Insurance premium'),
    (_r(r'\bsip\b|mutual fund|\bmf\b|zerodha|groww|upstox|kuvera|smallcase|\bnps\b|\bppf\b|\belss\b|angel one|paytm money|indmoney|et money'), Categories.investments, 'SIP / mutual fund'),
    (_r(r'\bemi\b|loan|bajaj ?finance|home credit|nach|ecs|\be?ach[\s\-:]*d(?:r|ebit)?\b'), Categories.loanEmi, 'Loan EMI'),
    (_r(r'charges|charge|fee\b|fees|gst on|sms alert|annual fee|penalty|late payment|amc'), Categories.bankCharges, 'Bank charges'),
    (_r(r'dividend|mutual fund|redemption|zerodha|groww|upstox|kuvera|coin|nse|bse'), Categories.investmentReturns, 'Investments'),
  ];

  static RegExp _r(String p) => RegExp(p, caseSensitive: false);

  CategorizationResult categorize(CategorizationInput input) {
    // 1. Learned merchant mappings win.
    for (final name in [input.merchant, input.counterparty]) {
      final mapped = merchantMappings[merchantKey(name)];
      if (mapped != null) {
        final parts = mapped.split('/');
        return CategorizationResult(Categories.byId(parts.first), parts.length > 1 ? parts[1] : null, 1.0, matchedBy: 'merchant-mapping');
      }
    }

    // 2. Strong signals from the transaction type.
    final typed = _byType(input);
    if (typed != null) return typed;

    final haystack = [input.merchant, input.counterparty, input.narration, input.upiId].whereType<String>().join(' ');

    // 3. Keyword rules.
    for (final (re, cat, sub) in _rules) {
      if (!re.hasMatch(haystack)) continue;
      if (cat.isIncome != (input.direction == TxDirection.inflow)) {
        // An inflow from "Amazon" is most likely a refund.
        if (input.direction == TxDirection.inflow && !cat.isIncome) {
          return CategorizationResult(Categories.refund, 'Merchant credit', 0.6, matchedBy: 'keyword-inflow');
        }
        continue;
      }
      final strong = input.merchant != null && re.hasMatch(input.merchant!);
      return CategorizationResult(cat, sub, strong ? 0.85 : 0.7, matchedBy: 'keyword');
    }

    // 4. Person-to-person heuristics.
    if (input.direction == TxDirection.outflow && _looksLikePerson(input)) {
      return const CategorizationResult(Categories.personalTransfer, 'Friends & family', 0.6, matchedBy: 'p2p');
    }
    if (input.direction == TxDirection.inflow) {
      if (input.paymentMode == PaymentMode.neft || input.paymentMode == PaymentMode.rtgs) {
        return const CategorizationResult(Categories.otherIncome, 'Bank transfer', 0.5, needsReview: true, matchedBy: 'fallback');
      }
      return const CategorizationResult(Categories.otherIncome, null, 0.4, needsReview: true, matchedBy: 'fallback');
    }
    return const CategorizationResult(Categories.others, null, 0.2, needsReview: true, matchedBy: 'fallback');
  }

  CategorizationResult? _byType(CategorizationInput i) => switch (i.type) {
        TxType.salaryCredit => const CategorizationResult(Categories.salary, 'Monthly salary', 0.95, matchedBy: 'type'),
        TxType.interestCredit => const CategorizationResult(Categories.interest, 'Savings interest', 0.95, matchedBy: 'type'),
        TxType.refund || TxType.reversed => const CategorizationResult(Categories.refund, null, 0.9, matchedBy: 'type'),
        TxType.cashDeposit => const CategorizationResult(Categories.cashDeposit, null, 0.9, matchedBy: 'type'),
        TxType.atmWithdrawal => const CategorizationResult(Categories.atm, 'Cash withdrawal', 0.95, matchedBy: 'type'),
        TxType.emiDebit => const CategorizationResult(Categories.loanEmi, 'Loan EMI', 0.9, matchedBy: 'type'),
        TxType.creditCardBillPayment when i.direction == TxDirection.outflow =>
          const CategorizationResult(Categories.creditCardPayment, 'Card bill', 0.9, matchedBy: 'type'),
        _ => null,
      };

  bool _looksLikePerson(CategorizationInput i) {
    if (i.paymentMode != PaymentMode.upi && i.paymentMode != PaymentMode.imps && i.paymentMode != PaymentMode.neft) {
      return false;
    }
    final upi = i.upiId ?? '';
    if (RegExp(r'^\d{10}@').hasMatch(upi)) return true;
    final name = (i.counterparty ?? '').trim();
    if (name.isEmpty) return false;
    final words = name.split(RegExp(r'\s+'));
    // "Paytm QR ••1011" etc. are shops paid by QR, not people.
    final businessy = RegExp(r'(pvt|ltd|llp|limited|enterprises|store|services|technologies|traders|retail|india|payments|merchant|\bqr\b)',
        caseSensitive: false);
    return words.length >= 2 && words.length <= 4 && !businessy.hasMatch(name);
  }
}

/// Moving saved transactions into the categories added later (Tea & Coffee,
/// Non-Veg, Vegetables, Home Appliances, Electrical & Electronics, Gas).
abstract final class Recategorize {
  static const newCategoryIds = {'tea_coffee', 'non_veg', 'vegetables', 'home_appliances', 'electronics', 'gas'};

  /// Where the old rules filed these payees before the new categories existed.
  static const fromCategoryIds = {'food_dining', 'shopping', 'groceries', 'fuel', 'personal_transfer', 'others'};

  /// The new category for [t], or null to leave it alone: only when the
  /// current rules put it in a new category, it sits in one the old rules
  /// would have used, and the user didn't choose its category (a correction
  /// or a learned merchant rule sets confidence to 1).
  static CategorizationResult? forSaved(FinancialTransaction t, CategorizationEngine engine) {
    if (t.categoryConfidence >= 1 || !fromCategoryIds.contains(t.categoryId)) return null;
    final r = engine.categorize(CategorizationInput(
      direction: t.direction,
      type: t.transactionType,
      paymentMode: t.paymentMode,
      merchant: t.merchant,
      counterparty: t.counterparty,
      narration: t.narration,
      upiId: t.upiId,
    ));
    if (r.matchedBy == 'merchant-mapping' || !newCategoryIds.contains(r.category.id) || r.category.id == t.categoryId) return null;
    return r;
  }
}
