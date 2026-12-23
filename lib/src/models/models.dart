double _money(dynamic value) => double.tryParse('$value') ?? 0;
int _integer(dynamic value) => int.tryParse('$value') ?? 0;
String _htmlText(dynamic value) {
  var text = '$value';
  text = text
      .replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<\s*li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(
        RegExp(
          r'<\s*/\s*(p|div|h[1-6]|li|ul|ol|section|article)\s*>',
          caseSensitive: false,
        ),
        '\n',
      )
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&#038;', '&')
      .replaceAll('&#38;', '&')
      .replaceAll('&#36;', r'$')
      .replaceAll('&#036;', r'$')
      .replaceAll('&dollar;', r'$')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#8211;', '–')
      .replaceAll('&#8212;', '—')
      .replaceAll('&#8220;', '“')
      .replaceAll('&#8221;', '”');
  return text
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n\n')
      .trim();
}

List<String> _textList(dynamic value) {
  if (value is List) {
    return value
        .map(
          (item) => item is Map
              ? (item['name'] ?? item['title'] ?? item['value'] ?? '')
              : item,
        )
        .map(_htmlText)
        .where((item) => item.isNotEmpty)
        .toList();
  }
  final text = _htmlText(value ?? '');
  if (text.isEmpty) return const [];
  return text
      .split(RegExp(r'\n\s*\n|\r?\n'))
      .map((item) => item.replaceFirst(RegExp(r'^[•\-–✓]\s*'), '').trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

class TourImage {
  final String url;
  final String alt;
  const TourImage({this.url = '', this.alt = ''});
  factory TourImage.fromJson(Map<String, dynamic> json) =>
      TourImage(url: '${json['url'] ?? ''}', alt: '${json['alt'] ?? ''}');
}

class TourCategory {
  final int id;
  final String name;
  final String slug;
  final int count;
  final String image;
  const TourCategory({
    this.id = 0,
    this.name = '',
    this.slug = '',
    this.count = 0,
    this.image = '',
  });
  factory TourCategory.fromJson(Map<String, dynamic> json) => TourCategory(
    id: _integer(json['id']),
    name: '${json['name'] ?? ''}',
    slug: '${json['slug'] ?? ''}',
    count: _integer(json['count']),
    image: '${json['image'] ?? ''}',
  );
}

class TourOption {
  final String id;
  final String name;
  final double price;
  final String pricing;
  const TourOption({
    this.id = '',
    this.name = '',
    this.price = 0,
    this.pricing = 'flat',
  });
  factory TourOption.fromJson(Map<String, dynamic> json) => TourOption(
    id: '${json['id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    price: _money(json['price']),
    pricing: '${json['pricing'] ?? 'flat'}',
  );
}

class TourAttribute {
  final String name;
  final String value;
  const TourAttribute({this.name = '', this.value = ''});
  factory TourAttribute.fromJson(Map<String, dynamic> json) => TourAttribute(
    name: _htmlText(json['name'] ?? ''),
    value: _htmlText(json['value'] ?? json['options'] ?? ''),
  );
}

class Tour {
  final int id;
  final String name;
  final String description;
  final String shortDescription;
  final double price;
  final double adultPrice;
  final double childPrice;
  final double infantPrice;
  final String duration;
  final String meeting;
  final String language;
  final String tripType;
  final int maxTravelers;
  final double rating;
  final int reviews;
  final List<TourImage> images;
  final List<TourCategory> categories;
  final List<TourOption> options;
  final List<TourAttribute> attributes;
  final List<String> included;
  final List<String> excluded;
  final List<String> itinerary;
  final String cancellation;

  const Tour({
    this.id = 0,
    this.name = '',
    this.description = '',
    this.shortDescription = '',
    this.price = 0,
    this.adultPrice = 0,
    this.childPrice = 0,
    this.infantPrice = 0,
    this.duration = '',
    this.meeting = '',
    this.language = 'English',
    this.tripType = 'Private',
    this.maxTravelers = 18,
    this.rating = 0,
    this.reviews = 0,
    this.images = const [],
    this.categories = const [],
    this.options = const [],
    this.attributes = const [],
    this.included = const [],
    this.excluded = const [],
    this.itinerary = const [],
    this.cancellation = '',
  });

  String get imageUrl => images.isEmpty ? '' : images.first.url;
  double get displayPrice => adultPrice > 0 ? adultPrice : price;
  String get summary =>
      shortDescription.isNotEmpty ? shortDescription : description;

  factory Tour.fromJson(Map<String, dynamic> json) => Tour(
    id: _integer(json['id']),
    name: _htmlText(json['name'] ?? ''),
    description: _htmlText(json['description'] ?? ''),
    shortDescription: _htmlText(json['short_description'] ?? ''),
    price: _money(json['price']),
    adultPrice: _money(json['adult_price']),
    childPrice: _money(json['child_price']),
    infantPrice: _money(json['infant_price']),
    duration: '${json['duration'] ?? ''}',
    meeting: '${json['meeting'] ?? ''}',
    language: '${json['language'] ?? 'English'}',
    tripType: '${json['trip_type'] ?? 'Private'}',
    maxTravelers: _integer(json['max_travelers']),
    rating: _money(json['rating']),
    reviews: _integer(json['reviews']),
    images: (json['images'] as List? ?? [])
        .map((e) => TourImage.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    categories: (json['categories'] as List? ?? [])
        .map((e) => TourCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    options: (json['options'] as List? ?? [])
        .map((e) => TourOption.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    attributes: (json['attributes'] as List? ?? [])
        .map((e) => TourAttribute.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.name.isNotEmpty && e.value.isNotEmpty)
        .toList(),
    included: _textList(json['included']),
    excluded: _textList(json['excluded']),
    itinerary: _textList(json['itinerary']),
    cancellation: _htmlText(json['cancellation'] ?? ''),
  );
}

class PaymentGateway {
  final String id;
  final String title;
  final String description;
  final String icon;
  const PaymentGateway({
    this.id = '',
    this.title = '',
    this.description = '',
    this.icon = '',
  });
  factory PaymentGateway.fromJson(Map<String, dynamic> json) => PaymentGateway(
    id: '${json['id'] ?? ''}',
    title: _htmlText(json['title'] ?? ''),
    description: _htmlText(json['description'] ?? ''),
    icon: '${json['icon'] ?? ''}',
  );
}

class AppConfig {
  final String siteName;
  final String currency;
  final String currencySymbol;
  final String supportPhone;
  final String supportEmail;
  final String aboutUs;
  final String refundPolicy;
  final String whatsapp;
  final List<String> aboutImages;
  final Map<String, String> socialLinks;
  final List<ReviewPlatform> reviewPlatforms;
  final List<PaymentGateway> paymentGateways;
  const AppConfig({
    this.siteName = 'Egy Excursions',
    this.currency = 'USD',
    this.currencySymbol = r'$',
    this.supportPhone = '',
    this.supportEmail = '',
    this.aboutUs = '',
    this.refundPolicy = '',
    this.whatsapp = '',
    this.aboutImages = const [],
    this.socialLinks = const {},
    this.reviewPlatforms = const [],
    this.paymentGateways = const [],
  });
  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
    siteName: '${json['site_name'] ?? 'Egy Excursions'}',
    currency: '${json['currency'] ?? 'USD'}',
    currencySymbol: _htmlText(json['currency_symbol'] ?? r'$'),
    supportPhone: '${json['support_phone'] ?? ''}',
    supportEmail: '${json['support_email'] ?? ''}',
    aboutUs: '${json['about_us'] ?? ''}',
    refundPolicy: '${json['refund_policy'] ?? ''}',
    whatsapp: '${json['whatsapp'] ?? json['support_phone'] ?? ''}',
    aboutImages: List<String>.from(json['about_images'] as List? ?? const []),
    socialLinks: Map<String, String>.from(
      (json['social_links'] as Map?) ?? const {},
    ),
    reviewPlatforms: (json['review_platforms'] as List? ?? [])
        .map((e) => ReviewPlatform.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    paymentGateways: (json['payment_gateways'] as List? ?? [])
        .map((e) => PaymentGateway.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class ReviewPlatform {
  final String name;
  final double rating;
  final int reviews;
  final String url;
  const ReviewPlatform({
    this.name = '',
    this.rating = 0,
    this.reviews = 0,
    this.url = '',
  });
  factory ReviewPlatform.fromJson(Map<String, dynamic> json) => ReviewPlatform(
    name: '${json['name'] ?? ''}',
    rating: _money(json['rating']),
    reviews: _integer(json['reviews']),
    url: '${json['url'] ?? ''}',
  );
}

class AppUser {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String company;
  const AppUser({
    this.id = 0,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.role = 'customer',
    this.company = '',
  });
  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: _integer(json['id']),
    name: '${json['name'] ?? ''}',
    email: '${json['email'] ?? ''}',
    phone: '${json['phone'] ?? ''}',
    role: '${json['role'] ?? 'customer'}',
    company: '${json['company'] ?? ''}',
  );
}

class BookingItem {
  final String name;
  final int quantity;
  final double total;
  final String tourDate;
  final String pickup;
  final String travelers;
  final String options;
  final String image;

  const BookingItem({
    this.name = '',
    this.quantity = 1,
    this.total = 0,
    this.tourDate = '',
    this.pickup = '',
    this.travelers = '',
    this.options = '',
    this.image = '',
  });

  factory BookingItem.fromJson(Map<String, dynamic> json) => BookingItem(
    name: '${json['name'] ?? ''}',
    quantity: _integer(json['quantity']),
    total: _money(json['total']),
    tourDate: '${json['date'] ?? json['tour_date'] ?? ''}',
    pickup: '${json['pickup'] ?? ''}',
    travelers: '${json['travelers'] ?? ''}',
    options: '${json['options'] ?? ''}',
    image: '${json['image'] ?? ''}',
  );
}

class Booking {
  final int id;
  final String number;
  final String status;
  final double total;
  final String currency;
  final String date;
  final String paymentMethod;
  final String paymentMethodTitle;
  final String paidDate;
  final String customerNote;
  final List<BookingItem> items;
  const Booking({
    this.id = 0,
    this.number = '',
    this.status = '',
    this.total = 0,
    this.currency = 'USD',
    this.date = '',
    this.paymentMethod = '',
    this.paymentMethodTitle = '',
    this.paidDate = '',
    this.customerNote = '',
    this.items = const [],
  });
  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: _integer(json['id']),
    number: '${json['number'] ?? ''}',
    status: '${json['status'] ?? ''}',
    total: _money(json['total']),
    currency: '${json['currency'] ?? 'USD'}',
    date: '${json['date'] ?? ''}',
    paymentMethod: '${json['payment_method'] ?? ''}',
    paymentMethodTitle: '${json['payment_method_title'] ?? ''}',
    paidDate: '${json['paid_date'] ?? ''}',
    customerNote: '${json['customer_note'] ?? ''}',
    items: (json['items'] as List? ?? [])
        .map((e) => BookingItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class TourReview {
  final int id;
  final int tourId;
  final String author;
  final String avatar;
  final String comment;
  final String date;
  final double rating;
  final bool verified;
  final String source;
  final String sourceUrl;

  const TourReview({
    this.id = 0,
    this.tourId = 0,
    this.author = '',
    this.avatar = '',
    this.comment = '',
    this.date = '',
    this.rating = 0,
    this.verified = false,
    this.source = '',
    this.sourceUrl = '',
  });

  factory TourReview.fromJson(Map<String, dynamic> json) => TourReview(
    id: _integer(json['id']),
    tourId: _integer(json['tour_id']),
    author: '${json['author'] ?? json['name'] ?? 'Traveler'}',
    avatar: '${json['avatar'] ?? ''}',
    comment: '${json['comment'] ?? json['review'] ?? ''}',
    date: '${json['date'] ?? ''}',
    rating: _money(json['rating']),
    verified: json['verified'] == true || json['verified'] == 1,
    source: '${json['source'] ?? ''}',
    sourceUrl: '${json['source_url'] ?? ''}',
  );
}

class ExperiencePhoto {
  final int id;
  final int tourId;
  final String url;
  final String title;
  final String destination;
  const ExperiencePhoto({
    this.id = 0,
    this.tourId = 0,
    this.url = '',
    this.title = '',
    this.destination = '',
  });
  factory ExperiencePhoto.fromJson(Map<String, dynamic> json) =>
      ExperiencePhoto(
        id: _integer(json['id']),
        tourId: _integer(json['tour_id']),
        url: '${json['url'] ?? json['image'] ?? ''}',
        title: '${json['title'] ?? ''}',
        destination: '${json['destination'] ?? ''}',
      );
}

class TourSelection {
  final Tour tour;
  final DateTime date;
  final String pickup;
  final int adults;
  final int children;
  final int infants;
  final List<TourOption> options;

  const TourSelection({
    required this.tour,
    required this.date,
    required this.pickup,
    this.adults = 1,
    this.children = 0,
    this.infants = 0,
    this.options = const [],
  });

  int get travelerCount => adults + children + infants;
  double get total {
    var value =
        adults * tour.displayPrice +
        children * tour.childPrice +
        infants * tour.infantPrice;
    for (final option in options) {
      value +=
          option.price *
          (option.pricing == 'per_person' ? adults + children : 1);
    }
    return value;
  }

  Map<String, dynamic> toJson() => {
    'tour_id': tour.id,
    'date':
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'pickup': pickup,
    'adults': adults,
    'children': children,
    'infants': infants,
    'options': options.map((item) => item.id).toList(),
  };
}

class CheckoutSession {
  final int bookingId;
  final String bookingNumber;
  final String status;
  final String paymentUrl;
  final String successUrl;
  final String cancelUrl;
  const CheckoutSession({
    this.bookingId = 0,
    this.bookingNumber = '',
    this.status = '',
    this.paymentUrl = '',
    this.successUrl = '',
    this.cancelUrl = '',
  });
  factory CheckoutSession.fromJson(Map<String, dynamic> json) =>
      CheckoutSession(
        bookingId: _integer(json['booking_id'] ?? json['order_id']),
        bookingNumber:
            '${json['booking_number'] ?? json['order_number'] ?? ''}',
        status: '${json['status'] ?? 'pending'}',
        paymentUrl: '${json['payment_url'] ?? ''}',
        successUrl: '${json['success_url'] ?? ''}',
        cancelUrl: '${json['cancel_url'] ?? ''}',
      );
}
