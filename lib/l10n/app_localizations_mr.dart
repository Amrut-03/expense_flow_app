// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appTitle => 'ExpenseFlow';

  @override
  String get appTagline => 'ट्रॅक करा. बजेट ठरवा. शांतपणे.';

  @override
  String get onboarding_skip => 'वगळा';

  @override
  String get onboarding_next => 'पुढे';

  @override
  String get onboarding_getStarted => 'सुरू करा';

  @override
  String get onboarding_slide1Title => 'प्रत्येक खर्च ट्रॅक करा';

  @override
  String get onboarding_slide1Subtitle =>
      'स्मार्ट श्रेणी आणि सोप्या नोट्ससह कोणताही खर्च काही सेकंदात नोंदवा.';

  @override
  String get onboarding_slide2Title => 'तुम्हाला मार्गावर ठेवणारे बजेट';

  @override
  String get onboarding_slide2Subtitle =>
      'मासिक मर्यादा सेट करा आणि तुमचा पैसा नक्की कुठे जातोय ते पहा.';

  @override
  String get onboarding_slide3Title => 'आराम देणारी अंतर्दृष्टी';

  @override
  String get onboarding_slide3Subtitle =>
      'स्पष्ट अंतर्दृष्टी आणि स्मार्ट उद्दिष्टांसह तुमचा खर्च समजून घ्या.';

  @override
  String get common_retry => 'पुन्हा प्रयत्न करा';

  @override
  String get common_save => 'जतन करा';

  @override
  String get common_cancel => 'रद्द करा';

  @override
  String get common_delete => 'हटवा';

  @override
  String get common_edit => 'संपादित करा';

  @override
  String get common_google => 'Google';

  @override
  String get common_apple => 'Apple';

  @override
  String get common_language => 'भाषा';

  @override
  String get common_settings => 'सेटिंग्ज';

  @override
  String get common_loading => 'लोड होत आहे';

  @override
  String get common_somethingWentWrong => 'काहीतरी चुकले';

  @override
  String get auth_createAccount => 'खाते तयार करा';

  @override
  String get auth_signupSubtitle =>
      'सेकंदांत आपल्या खर्चावर नजर ठेवण्यास सुरुवात करा';

  @override
  String get auth_fullName => 'पूर्ण नाव';

  @override
  String get auth_nameRequired => 'नाव आवश्यक आहे';

  @override
  String get auth_emailAddress => 'ईमेल पत्ता';

  @override
  String get auth_emailRequired => 'ईमेल आवश्यक आहे';

  @override
  String get auth_invalidEmail => 'वैध ईमेल प्रविष्ट करा';

  @override
  String get auth_password => 'पासवर्ड';

  @override
  String get auth_passwordRequired => 'पासवर्ड आवश्यक आहे';

  @override
  String get auth_passwordMinChars => 'किमान 6 अक्षरे';

  @override
  String get auth_passwordsDoNotMatch => 'पासवर्ड जुळत नाहीत';

  @override
  String get auth_confirmPassword => 'पासवर्डची पुष्टी करा';

  @override
  String get auth_confirmPasswordRequired => 'आपल्या पासवर्डची पुष्टी करा';

  @override
  String get auth_orContinueWith => 'किंवा याद्वारे सुरू ठेवा';

  @override
  String get auth_alreadyHaveAccount => 'आधीच खाते आहे? ';

  @override
  String get auth_logIn => 'लॉग इन करा';

  @override
  String get auth_welcomeBack => 'पुन्हा स्वागत आहे';

  @override
  String get auth_loginSubtitle => 'खर्चाचा मागोवा ठेवण्यासाठी लॉग इन करा';

  @override
  String get auth_forgotPassword => 'पासवर्ड विसरलात?';

  @override
  String get auth_forgotPasswordTitle => 'पासवर्ड विसरलात';

  @override
  String get auth_forgotPasswordSubtitle =>
      'आपला ईमेल प्रविष्ट करा आणि आम्ही पासवर्ड रीसेट करण्यासाठी लिंक पाठवू';

  @override
  String get auth_sendResetLink => 'रीसेट लिंक पाठवा';

  @override
  String get auth_passwordResetSent => 'पासवर्ड रीसेट ईमेल पाठवला गेला आहे.';

  @override
  String get auth_dontHaveAccount => 'खाते नाही? ';

  @override
  String get auth_signUp => 'साइन अप करा';

  @override
  String get auth_logOut => 'लॉग आउट';

  @override
  String get auth_logOutQuestion => 'लॉग आउट करायचे?';

  @override
  String get auth_logOutSubtitle =>
      'आपल्या डेटामध्ये प्रवेश करण्यासाठी तुम्हाला पुन्हा साइन इन करावे लागेल.';

  @override
  String get settings_deleteAccount => 'खाते हटवा';

  @override
  String get settings_deleteAccountQuestion => 'तुमचे खाते हटवायचे?';

  @override
  String get settings_deleteAccountBody =>
      'यामुळे तुमचे ExpenseFlow खाते आणि त्यासोबत ठेवलेले खर्च, बजेट, सेटिंग्ज आणि रिपोर्ट या फोनवरून आणि क्लाउडमधून कायमचे हटवले जातील. तुम्ही तुमच्या गटांमधून बाहेर पडाल; इतर लोक अजूनही वापरत असलेल्या गटांमध्ये तुम्ही जोडलेले खर्च त्यांचा हिशेब बरोबर राहावा म्हणून तसेच राहतील. हे पूर्ववत करता येणार नाही.';

  @override
  String get settings_deleteAccountPasswordHint => 'तुमचा पासवर्ड';

  @override
  String get settings_deleteAccountGoogleNote =>
      'खात्री करण्यासाठी तुम्हाला तुमचे Google खाते निवडण्यास सांगितले जाईल.';

  @override
  String get settings_deleteAccountConfirm => 'कायमचे हटवा';

  @override
  String get settings_accountDeleted => 'तुमचे खाते हटवले गेले.';

  @override
  String get auth_profileUpdated => 'प्रोफाइल अपडेट झाले';

  @override
  String get settings_title => 'सेटिंग्ज';

  @override
  String get settings_darkMode => 'डार्क मोड';

  @override
  String get settings_notifications => 'सूचना';

  @override
  String get settings_currency => 'चलन';

  @override
  String get settings_exportData => 'डेटा एक्सपोर्ट करा';

  @override
  String get settings_editName => 'नाव संपादित करा';

  @override
  String get settings_editNameSubtitle =>
      'हे नाव आपल्या प्रोफाइलवर दाखवले जाते आणि आपल्या खात्यात जतन केले जाते';

  @override
  String get settings_yourName => 'आपले नाव';

  @override
  String get settings_nameCannotBeEmpty => 'नाव रिकामे असू शकत नाही';

  @override
  String get settings_changeCurrency => 'चलन बदला';

  @override
  String get settings_chooseCurrency => 'आपले आवडते चलन निवडा';

  @override
  String get settings_logReport => 'लॉग रिपोर्ट';

  @override
  String get settings_logReportGenerating => 'लॉग रिपोर्ट तयार केली जात आहे…';

  @override
  String get settings_logReportReady => 'लॉग रिपोर्ट तयार आहे';

  @override
  String get settings_logReportFailed => 'लॉग रिपोर्ट बनवता आली नाही';

  @override
  String get language_title => 'भाषा बदला';

  @override
  String get language_choose => 'आपली आवडती भाषा निवडा';

  @override
  String get dashboard_goodMorning => 'शुभ सकाळ';

  @override
  String get dashboard_goodAfternoon => 'शुभ दुपार';

  @override
  String get dashboard_goodEvening => 'शुभ संध्याकाळ';

  @override
  String get dashboard_goodNight => 'शुभ रात्री';

  @override
  String get dashboard_totalSpentThisMonth => 'या महिन्यातील एकूण खर्च';

  @override
  String get dashboard_categories => 'श्रेणी';

  @override
  String get dashboard_recent => 'अलीकडील';

  @override
  String get dashboard_noTransactionsToday => 'आज कोणतेही व्यवहार नाहीत';

  @override
  String get dashboard_spendingBreakdown => 'खर्चाचे विभाजन';

  @override
  String get dashboard_monthlyTrend => 'मासिक कल';

  @override
  String get addExpense_title => 'खर्च जोडा';

  @override
  String get addExpense_validAmount => 'कृपया वैध रक्कम प्रविष्ट करा';

  @override
  String get addExpense_selectCategory => 'कृपया एक श्रेणी निवडा';

  @override
  String get addExpense_titleRequired => 'शीर्षक आवश्यक आहे';

  @override
  String get addExpense_selectPaymentMethod => 'कृपया पेमेंट पद्धत निवडा';

  @override
  String get addExpense_added => 'खर्च यशस्वीरित्या जोडला गेला';

  @override
  String get addExpense_titleLabel => 'शीर्षक*';

  @override
  String get addExpense_expenseTitle => 'खर्चाचे शीर्षक';

  @override
  String get addExpense_categoryLabel => 'श्रेणी*';

  @override
  String get addExpense_paymentMethodLabel => 'पेमेंट पद्धत*';

  @override
  String get addExpense_note => 'नोट';

  @override
  String get addExpense_noteHint => 'नोट जोडा (ऐच्छिक)';

  @override
  String get editExpense_title => 'व्यवहार संपादित करा';

  @override
  String get editExpense_updated => 'खर्च यशस्वीरित्या अपडेट केला गेला';

  @override
  String get editExpense_deleted => 'खर्च यशस्वीरित्या हटवला गेला';

  @override
  String get detail_transactionDetails => 'व्यवहार तपशील';

  @override
  String get detail_deleteTransaction => 'व्यवहार हटवा';

  @override
  String get detail_deleteConfirm =>
      'आपल्याला खरोखर हा व्यवहार हटवायचा आहे का?';

  @override
  String get detail_date => 'दिनांक';

  @override
  String get detail_category => 'श्रेणी';

  @override
  String get detail_paymentMethod => 'पेमेंट पद्धत';

  @override
  String get detail_currency => 'चलन';

  @override
  String get detail_noNote => 'कोणतीही नोट जोडलेली नाही.';

  @override
  String get budget_title => 'बजेट';

  @override
  String get budget_totalSpentThisMonth => 'या महिन्यातील एकूण खर्च';

  @override
  String get budget_noExpensesYet => 'अजून कोणताही खर्च नाही';

  @override
  String get budget_setFirstBudget => 'आपले पहिले बजेट सेट करा';

  @override
  String get budget_setFirstBudgetSubtitle =>
      'प्रत्येक श्रेणीस मासिक मर्यादा द्या म्हणजे तुम्हाला पैसे कुठे खर्च होत आहेत हे दिसेल आणि मर्यादेत राहाल.';

  @override
  String get budget_createYourBudget => 'आपले बजेट तयार करा';

  @override
  String get budget_skipForNow => 'आत्तासाठी वगळा';

  @override
  String get budget_notifiedBeforeOverspend =>
      'जास्त खर्च करण्यापूर्वी सूचना मिळवा';

  @override
  String get budget_spendingTrends => 'श्रेणीनुसार खर्चाचे कल पहा';

  @override
  String get budget_editBudgets => 'बजेट संपादित करा';

  @override
  String get budget_createBudget => 'बजेट तयार करा';

  @override
  String get budget_createHint =>
      'प्रत्येक श्रेणीसाठी मासिक मर्यादा सेट करा. तुम्ही या कधीही बदलू शकता.';

  @override
  String get budget_totalMonthlyBudget => 'एकूण मासिक बजेट';

  @override
  String get budget_periodMonthly => 'मासिक';

  @override
  String get budget_periodQuarterly => 'त्रैमासिक';

  @override
  String get budget_periodYearly => 'वार्षिक';

  @override
  String get budget_periodNoLimit => 'मर्यादा नाही';

  @override
  String budget_percentUsed(String percent) {
    return '$percent% वापरले';
  }

  @override
  String get budget_spendingBreakdown => 'खर्चाचा तपशील';

  @override
  String get budget_others => 'इतर';

  @override
  String budget_spentAmount(String amount) {
    return '$amount खर्च केला';
  }

  @override
  String budget_ofAmount(String amount) {
    return '$amount पैकी';
  }

  @override
  String get notifications_title => 'सूचना';

  @override
  String get notifications_allCaughtUp => 'सर्व वाचले';

  @override
  String get notifications_none => 'आपल्याकडे कोणतीही नवीन सूचना नाही.';

  @override
  String get notifications_budgetLimitReached => 'बजेट मर्यादा गाठली';

  @override
  String get notifications_budgetLimitMsg =>
      'आपण या महिन्यात आपल्या शॉपिंग बजेटचा 80% वापर केला आहे.';

  @override
  String get notifications_dataSynced => 'डेटा सिंक झाला';

  @override
  String get notifications_dataSyncedMsg =>
      'आपले खर्च क्लाउडवर यशस्वीरित्या सिंक झाले.';

  @override
  String get notifications_spendingInsight => 'खर्च अंतर्दृष्टी';

  @override
  String get notifications_spendingInsightMsg =>
      'आपला मनोरंजन खर्च मागील महिन्यापेक्षा 15% कमी आहे.';

  @override
  String get notifications_twoHoursAgo => '2 तासांपूर्वी';

  @override
  String get notifications_yesterday => 'काल';

  @override
  String get notifications_twoDaysAgo => '2 दिवसांपूर्वी';

  @override
  String get category_food => 'अन्न';

  @override
  String get category_bills => 'बिले';

  @override
  String get category_shopping => 'खरेदी';

  @override
  String get category_transport => 'वाहतूक';

  @override
  String get category_entertainment => 'मनोरंजन';

  @override
  String get category_health => 'आरोग्य';

  @override
  String get category_travel => 'प्रवास';

  @override
  String get category_education => 'शिक्षण';

  @override
  String get category_other => 'इतर';

  @override
  String get payment_cash => 'रोख';

  @override
  String get payment_card => 'कार्ड';

  @override
  String get payment_upi => 'UPI';

  @override
  String get payment_bankTransfer => 'बँक ट्रान्सफर';

  @override
  String get payment_other => 'इतर';

  @override
  String sync_savedLocalNotSynced(String message) {
    return 'स्थानिकरित्या जतन केले. सिंक झाले नाही: $message';
  }

  @override
  String sync_showingSavedData(String message) {
    return 'जतन केलेला डेटा दाखवत आहे. रीफ्रेश अयशस्वी: $message';
  }

  @override
  String sync_liveSyncFailed(String message) {
    return 'लाइव्ह सिंक अयशस्वी: $message';
  }

  @override
  String get sync_ratesUnavailable =>
      'लाइव्ह विनिमय दर उपलब्ध नाहीत. रक्कम INR मध्ये दाखवली आहे.';

  @override
  String get error_default => 'काहीतरी चुकले.';

  @override
  String get error_noConnection =>
      'सर्व्हरपर्यंत पोहोचू शकलो नाही. आपले कनेक्शन तपासा.';

  @override
  String get error_timeout => 'विनंती संपुष्टात आली. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get error_invalidData =>
      'प्राप्त डेटा अवैध होता. कृपया पुन्हा प्रयत्न करा.';

  @override
  String error_serverError(String status) {
    return 'सर्व्हर त्रुटी ($status). कृपया नंतर पुन्हा प्रयत्न करा.';
  }

  @override
  String get transaction_searchHint => '🔍 व्यवहार शोधा';

  @override
  String get transaction_newest => 'नवीनतम';

  @override
  String get transaction_oldest => 'सर्वात जुने';

  @override
  String get transaction_highestAmount => 'सर्वाधिक रक्कम';

  @override
  String get transaction_lowestAmount => 'सर्वात कमी रक्कम';

  @override
  String get transaction_today => 'आज';

  @override
  String get transaction_yesterday => 'काल';

  @override
  String get addExpense_merchantLabel => 'दुकानदार/व्यापारी (पर्यायी)';

  @override
  String get addExpense_merchantHint => 'उदा. Swiggy, Amazon, D-Mart';

  @override
  String get addExpense_repeatLabel => 'पुनरावृत्ती';

  @override
  String get recurrence_none => 'कधीच नाही';

  @override
  String get recurrence_daily => 'दररोज';

  @override
  String get recurrence_weekly => 'साप्ताहिक';

  @override
  String get recurrence_monthly => 'मासिक';

  @override
  String get recurrence_yearly => 'वार्षिक';

  @override
  String get detail_merchant => 'व्यापारी';

  @override
  String get detail_paidAmount => 'भरलेली रक्कम';

  @override
  String get detail_recurring => 'आवर्ती';

  @override
  String get recurring_title => 'आवर्ती खर्च';

  @override
  String get recurring_emptyTitle => 'कोणतेही आवर्ती खर्च नाहीत';

  @override
  String get recurring_emptyHint =>
      'भाडे, EMI किंवा सबस्क्रिप्शन आपोआप नोंदवण्यासाठी खर्च जोडताना \'पुनरावृत्ती\' निवडा.';

  @override
  String recurring_nextDue(String date) {
    return 'पुढील: $date';
  }

  @override
  String get recurring_paused => 'थांबवले';

  @override
  String get recurring_deleteTitle => 'आवर्ती खर्च हटवायचा?';

  @override
  String get recurring_deleteMessage =>
      'यापुढे नवीन नोंदी तयार होणार नाहीत. आधी नोंदवलेले खर्च तसेच राहतील.';

  @override
  String get settings_recurring => 'आवर्ती खर्च';

  @override
  String get settings_appLock => 'ॲप लॉक';

  @override
  String get appLock_lockedTitle => 'ExpenseFlow लॉक आहे';

  @override
  String get appLock_lockedSubtitle => 'तुमचे खर्च पाहण्यासाठी अनलॉक करा';

  @override
  String get appLock_unlock => 'अनलॉक करा';

  @override
  String get appLock_reason => 'ExpenseFlow अनलॉक करा';

  @override
  String get appLock_failed =>
      'तुमची ओळख पडताळता आली नाही. पुन्हा प्रयत्न करा.';

  @override
  String get appLock_lockedOut =>
      'खूप जास्त प्रयत्न. थोड्या वेळाने पुन्हा प्रयत्न करा.';

  @override
  String get appLock_enableReason => 'ॲप लॉक सुरू करण्यासाठी पुष्टी करा';

  @override
  String get appLock_disableReason => 'ॲप लॉक बंद करण्यासाठी पुष्टी करा';

  @override
  String get appLock_unavailable =>
      'आधी तुमच्या डिव्हाइसवर स्क्रीन लॉक किंवा फिंगरप्रिंट सेट करा.';

  @override
  String get addExpense_categorySuggested => '✨ सुचवलेले';

  @override
  String budget_paceAtRisk(String date) {
    return 'या वेगाने $date च्या सुमारास संपेल';
  }

  @override
  String budget_paceExceeded(String amount) {
    return 'बजेटपेक्षा $amount जास्त';
  }

  @override
  String budget_paceOnTrack(String amount, int days) {
    return 'योग्य मार्गावर · $days दिवस $amount/दिवस';
  }

  @override
  String get capture_add => 'जोडा';

  @override
  String capture_banner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'तुमच्या SMS मध्ये $count पेमेंट सापडले',
      one: 'तुमच्या SMS मध्ये 1 पेमेंट सापडले',
    );
    return '$_temp0';
  }

  @override
  String get capture_defaultTitle => 'पेमेंट';

  @override
  String get capture_dismiss => 'काढा';

  @override
  String get capture_emptyHint =>
      'नवीन बँक आणि UPI पेमेंट पुष्टीसाठी येथे दिसतील.';

  @override
  String get capture_emptyTitle => 'सर्व पाहिले';

  @override
  String get capture_possibleDuplicate => 'तुम्ही हे आधीच नोंदवले असू शकते';

  @override
  String get capture_review => 'पाहा';

  @override
  String get capture_showSms => 'SMS दाखवा';

  @override
  String get capture_title => 'ओळखलेली पेमेंट्स';

  @override
  String get capture_tooLarge =>
      'ही रक्कम प्रति-खर्च मर्यादेपेक्षा जास्त आहे. ती स्वतः जोडा.';

  @override
  String get capture_unknownMerchant => 'अज्ञात प्राप्तकर्ता';

  @override
  String get categories_add => 'नवीन श्रेणी';

  @override
  String get categories_archiveMessage =>
      'ती निवड सूचीतून लपवली जाईल. त्यातील आधीचे खर्च तसेच राहतील.';

  @override
  String categories_archiveTitle(String name) {
    return '\"$name\" हटवायची?';
  }

  @override
  String get categories_builtIn => 'अंगभूत';

  @override
  String get categories_colorLabel => 'रंग';

  @override
  String get categories_editTitle => 'श्रेणी संपादित करा';

  @override
  String get categories_emptyHint =>
      'तुमची स्वतःची जोडा, जसे भाडे, किराणा किंवा कामवाली.';

  @override
  String get categories_errorDuplicate => 'या नावाची श्रेणी आधीच आहे';

  @override
  String get categories_errorEmpty => 'नाव लिहा';

  @override
  String get categories_errorTooLong => 'नाव खूप मोठे आहे';

  @override
  String get categories_errorTooMany =>
      'तुम्ही श्रेणींच्या मर्यादेपर्यंत पोहोचलात';

  @override
  String get categories_iconLabel => 'चिन्ह';

  @override
  String get categories_nameHint => 'उदा. भाडे, किराणा, पाळीव प्राणी';

  @override
  String get categories_nameLabel => 'नाव';

  @override
  String get categories_newTitle => 'नवीन श्रेणी';

  @override
  String get categories_title => 'श्रेणी';

  @override
  String get categories_yours => 'तुमच्या श्रेणी';

  @override
  String get goals_addMoney => 'पैसे जोडा';

  @override
  String get goals_amountHint => 'रक्कम';

  @override
  String goals_by(String date) {
    return '$date पर्यंत';
  }

  @override
  String get goals_complete => 'ध्येय पूर्ण 🎉';

  @override
  String get goals_delete => 'ध्येय हटवा';

  @override
  String get goals_emptyHint =>
      'सहल, फोन किंवा आपत्कालीन निधीसाठी बचत करा आणि रोज किती बाजूला ठेवायचे ते पाहा.';

  @override
  String get goals_emptyTitle => 'अजून कोणतेही बचत ध्येय नाही';

  @override
  String get goals_initialLabel => 'आधीच बचत केलेली (पर्यायी)';

  @override
  String get goals_nameHint => 'उदा. गोवा सहल';

  @override
  String get goals_new => 'नवीन ध्येय';

  @override
  String get goals_overdue => 'लक्ष्य तारीख उलटली';

  @override
  String goals_perDay(String amount, int days) {
    return '$amount/दिवस बचत करा · $days दिवस बाकी';
  }

  @override
  String get goals_pickDate => 'लक्ष्य तारीख निवडा (पर्यायी)';

  @override
  String goals_remaining(String amount) {
    return '$amount बाकी';
  }

  @override
  String goals_savedOf(String saved, String target) {
    return '$target पैकी $saved';
  }

  @override
  String goals_targetLabel(String symbol) {
    return 'लक्ष्य ($symbol)';
  }

  @override
  String get goals_title => 'बचत ध्येये';

  @override
  String get goals_withdraw => 'काढा';

  @override
  String safeToSpend_afterBills(String amount) {
    return 'येणाऱ्या बिलांसाठी $amount बाजूला ठेवल्यानंतर';
  }

  @override
  String get safeToSpend_basedOnBudgets =>
      'तुमच्या बजेटमध्ये उरलेल्या रकमेवर आधारित';

  @override
  String safeToSpend_overBudget(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बजेट मर्यादेपेक्षा जास्त आहेत',
      one: '1 बजेट मर्यादेपेक्षा जास्त आहे',
    );
    return '$_temp0';
  }

  @override
  String get safeToSpend_setBudgetHint =>
      'रोज किती खर्च करू शकता हे पाहण्यासाठी बजेट सेट करा';

  @override
  String get safeToSpend_title => 'आज सुरक्षित खर्च';

  @override
  String get settings_categories => 'श्रेणी';

  @override
  String get settings_goals => 'बचत ध्येये';

  @override
  String get settings_smsCapture => 'SMS मधून पेमेंट ओळखा';

  @override
  String get settings_subscriptions => 'सबस्क्रिप्शन';

  @override
  String get sms_disclosureAccept => 'परवानगी द्या';

  @override
  String get sms_disclosureBody =>
      'ExpenseFlow तुमची पेमेंट्स शोधण्यासाठी या फोनवरील बँक आणि UPI SMS वाचते. संदेश फक्त तुमच्या डिव्हाइसवर प्रक्रिया केले जातात आणि कधीही अपलोड किंवा शेअर केले जात नाहीत. प्रत्येक पेमेंट जतन करण्यापूर्वी तुम्ही त्याची पुष्टी करता. तुम्ही हे कधीही सेटिंग्जमध्ये बंद करू शकता.';

  @override
  String get sms_disclosureDecline => 'आता नाही';

  @override
  String get sms_disclosureTitle => 'SMS मधून पेमेंट ओळखायची?';

  @override
  String get sms_permissionDenied =>
      'SMS परवानगी आवश्यक आहे. तुम्ही ती सिस्टम सेटिंग्जमध्ये देऊ शकता.';

  @override
  String get subscriptions_emptyHint =>
      'एखादा व्यापारी दर आठवड्याला, महिन्याला किंवा वर्षाला सारखीच रक्कम घेतो, तेव्हा ते येथे दिसेल.';

  @override
  String get subscriptions_emptyTitle =>
      'अजून कोणतेही सबस्क्रिप्शन सापडले नाही';

  @override
  String get subscriptions_monthlyTotal =>
      'तुम्ही सबस्क्रिप्शनवर दरमहा साधारण इतका खर्च करता';

  @override
  String subscriptions_nextCharge(String date, String yearly) {
    return 'पुढील शुल्क $date · $yearly/वर्ष';
  }

  @override
  String get subscriptions_title => 'सबस्क्रिप्शन';

  @override
  String get subscriptions_track => 'आपोआप नोंदवा';

  @override
  String get subscriptions_tracked => 'आपोआप नोंदवले';

  @override
  String subscriptions_trackedMessage(String name) {
    return '$name आता आपोआप नोंदवले जाईल';
  }

  @override
  String subscriptions_yearlyTotal(String amount) {
    return '$amount प्रति वर्ष';
  }

  @override
  String get dashboard_paymentMethods => 'Payment methods';

  @override
  String get dashboard_spendCalendar => 'Spending calendar';

  @override
  String get insights_noSpendThisMonth => 'No spending logged this month yet.';

  @override
  String insights_digitalShare(String percent) {
    return '$percent% paid digitally this month';
  }

  @override
  String insights_digitalUp(String points) {
    return '▲ $points pts vs last month';
  }

  @override
  String insights_digitalDown(String points) {
    return '▼ $points pts vs last month';
  }

  @override
  String streak_current(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day no-spend streak',
      one: '1-day no-spend streak',
      zero: 'No no-spend streak right now',
    );
    return '$_temp0';
  }

  @override
  String streak_monthSummary(int count, int best) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no-spend days',
      one: '1 no-spend day',
    );
    return '$_temp0 this month · best run $best';
  }

  @override
  String get calendar_noSpend => 'no spending';

  @override
  String get notif_billReminders => 'Bill & EMI reminders';

  @override
  String get tax_label => 'कर वजावट';

  @override
  String get tax_none => 'काहीही नाही';

  @override
  String get tax_desc80C => 'LIC, PPF, ELSS, शिक्षण शुल्क, गृहकर्ज मुद्दल';

  @override
  String get tax_desc80D => 'आरोग्य विमा हप्ते आणि प्रतिबंधात्मक तपासणी';

  @override
  String get tax_descHra => 'भरलेले घरभाडे (सूट पगार आणि शहरावर अवलंबून)';

  @override
  String get tax_desc80G => 'पात्र संस्थांना दिलेल्या देणग्या';

  @override
  String get tax_desc80E => 'शैक्षणिक कर्जावरील व्याज';

  @override
  String get tax_summaryTitle => 'कर वजावट';

  @override
  String get settings_taxSummary => 'कर वजावट';

  @override
  String get tax_totalClaimable => 'अंदाजे वजावटपात्र रक्कम';

  @override
  String get tax_oldRegimeNote =>
      'फक्त जुन्या कर प्रणालीत लागू. हे केवळ मार्गदर्शन आहे, कर सल्ला नाही.';

  @override
  String get tax_emptyTitle => 'कर-टॅग केलेला खर्च नाही';

  @override
  String get tax_emptyHint =>
      'भाडे, विमा, शाळा शुल्क किंवा देणगी जोडताना टॅग करा, येथे वार्षिक वजावट सारांश दिसेल.';

  @override
  String tax_capUsed(String claimable, String cap) {
    return '$cap मर्यादेपैकी $claimable वापरले';
  }

  @override
  String tax_capRemaining(String amount) {
    return 'अजून $amount दावा करता येईल';
  }

  @override
  String get tax_noCap => 'निश्चित मर्यादा नाही';

  @override
  String tax_expenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खर्च',
      one: '1 खर्च',
    );
    return '$_temp0';
  }

  @override
  String get detail_taxTag => 'कर कलम';

  @override
  String get export_share => 'शेअर करा';

  @override
  String get rollover_title => 'उरलेले बजेट';

  @override
  String get rollover_hint =>
      'बजेट कालावधी संपल्यावर उरलेल्या रकमेचे काय करायचे.';

  @override
  String get rollover_rowLabel => 'रोलओव्हर';

  @override
  String get rollover_off => 'बंद';

  @override
  String get rollover_offHint => 'उरलेली रक्कम संपते';

  @override
  String get rollover_carryForward => 'पुढे न्या';

  @override
  String get rollover_carryForwardHint =>
      'मागील कालावधीतील उरलेली रक्कम या कालावधीच्या मर्यादेत जोडा';

  @override
  String get rollover_toGoalShort => 'बचत ध्येयात';

  @override
  String rollover_toGoalNamed(String goal) {
    return '$goal मध्ये बचत करा';
  }

  @override
  String get rollover_toGoalHint =>
      'प्रत्येक कालावधी संपल्यावर उरलेली रक्कम या ध्येयात जमा होईल';

  @override
  String get rollover_noGoals =>
      'उरलेले बजेट जमा करण्यासाठी बचत ध्येय तयार करा.';

  @override
  String rollover_includes(String amount) {
    return '$amount रोलओव्हर समाविष्ट';
  }

  @override
  String get settings_reports => 'स्टेटमेंट आणि एक्सपोर्ट';

  @override
  String get reports_title => 'स्टेटमेंट आणि एक्सपोर्ट';

  @override
  String get reports_statementTitle => 'मासिक स्टेटमेंट';

  @override
  String get reports_statementHint =>
      'एकूण, श्रेणी व पेमेंट पद्धतीनुसार तपशील आणि प्रत्येक व्यवहार असलेली PDF.';

  @override
  String get reports_noExpensesMonth => 'या महिन्यात खर्च नाही';

  @override
  String get reports_total => 'एकूण';

  @override
  String get reports_transactions => 'व्यवहार';

  @override
  String get reports_topCategory => 'सर्वाधिक श्रेणी';

  @override
  String get reports_sharePdf => 'PDF शेअर करा';

  @override
  String get reports_csvTitle => 'Excel (CSV) मध्ये एक्सपोर्ट';

  @override
  String get reports_csvHint =>
      'Excel, Google Sheets किंवा Numbers मध्ये उघडते.';

  @override
  String get reports_rangeThisMonth => 'हा महिना';

  @override
  String get reports_rangeLastMonth => 'मागील महिना';

  @override
  String get reports_rangeFinancialYear => 'हे आर्थिक वर्ष';

  @override
  String get reports_rangeAllTime => 'सर्व';

  @override
  String get reports_exportCsv => 'CSV एक्सपोर्ट करा';

  @override
  String get reports_taxLink => 'कर वजावट सारांश';

  @override
  String get reports_privacyNote =>
      'फाइल्स तुमच्या फोनवर तयार होतात. शेअर केल्याशिवाय काहीही अपलोड होत नाही.';

  @override
  String get export_nothing => 'या कालावधीत एक्सपोर्ट करण्यासारखे काही नाही';

  @override
  String get export_failed => 'फाइल तयार झाली नाही. पुन्हा प्रयत्न करा.';

  @override
  String get notif_captureAlerts => 'ओळखलेली पेमेंट्स';

  @override
  String capture_loggedFromNotification(String amount, String category) {
    return '$amount $category मध्ये नोंदवले';
  }

  @override
  String get voice_title => 'तुमचा खर्च बोला';

  @override
  String get voice_tapToSpeak => 'माइक दाबा आणि बोला';

  @override
  String get voice_listening => 'ऐकत आहे…';

  @override
  String get voice_examples =>
      'उदा. “चहा 20 रुपये”, “पेट्रोल 500 रोख” किंवा “Swiggy 250 UPI”. ओळख तुमच्या फोनवरच होते.';

  @override
  String get voice_onlineNote =>
      'ऑनलाइन ओळख तुमच्या आवाजाचे रेकॉर्डिंग मजकुरात बदलण्यासाठी इंटरनेटवरून तुमच्या फोनच्या स्पीच सेवेला (उदा. Google) पाठवते.';

  @override
  String get voice_useOnline => 'ऑनलाइन ओळख वापरा';

  @override
  String get voice_permissionDenied =>
      'व्हॉइस एंट्रीसाठी मायक्रोफोन परवानगी हवी. सेटिंग्जमध्ये सुरू करा.';

  @override
  String get voice_unavailable => 'या डिव्हाइसवर स्पीच ओळख उपलब्ध नाही.';

  @override
  String get voice_offlineUnavailable =>
      'या भाषेची ऑफलाइन स्पीच इंस्टॉल नाही. फोनच्या स्पीच सेटिंग्जमध्ये डाउनलोड करा किंवा ऑनलाइन ओळख वापरा.';

  @override
  String get voice_needsInternet =>
      'स्पीच सेवेशी जोडता आले नाही. इंटरनेट तपासा.';

  @override
  String get voice_noMatch => 'समजले नाही. माइक दाबून पुन्हा प्रयत्न करा.';

  @override
  String get voice_failed => 'काहीतरी चुकले. पुन्हा प्रयत्न करा.';

  @override
  String voice_filled(String transcript) {
    return '“$transcript” वरून भरले. तपासून सेव्ह करा.';
  }

  @override
  String get voice_button => 'बोलून जोडा';

  @override
  String get notif_loggingReminder => 'खर्च नोंदवण्याची आठवण';

  @override
  String notif_loggingLearned(String time) {
    return 'तुमच्या नेहमीच्या वेळी, साधारण $time. ज्या दिवशी खर्च नोंदवला असेल त्या दिवशी नाही.';
  }

  @override
  String notif_loggingDefault(String time) {
    return 'सध्या $time ला. तुमची नेहमीची वेळ कळल्यावर त्या वेळी येईल.';
  }

  @override
  String get events_title => 'इव्हेंट आणि सहली';

  @override
  String get events_settingsTile => 'इव्हेंट आणि सहली';

  @override
  String get events_new => 'नवीन इव्हेंट';

  @override
  String get events_edit => 'बदला';

  @override
  String get events_delete => 'हटवा';

  @override
  String get events_deleteConfirm =>
      'हा इव्हेंट हटवायचा? त्याचे खर्च राहतील आणि पुन्हा मासिक बजेटमध्ये मोजले जातील.';

  @override
  String get events_save => 'सेव्ह करा';

  @override
  String get events_emptyTitle => 'मोठ्या प्रसंगांचे नियोजन करा';

  @override
  String get events_emptyHint =>
      'दिवाळी, लग्न किंवा सहलीला सर्व श्रेणींमध्ये स्वतःचे बजेट द्या. सहलीसाठी वेगळे चलन वापरता येते.';

  @override
  String get events_kindFestival => 'सण';

  @override
  String get events_kindWedding => 'लग्न';

  @override
  String get events_kindTrip => 'सहल';

  @override
  String get events_kindOther => 'इतर';

  @override
  String get events_nameHint => 'नाव, उदा. दिवाळी 2026';

  @override
  String get events_nameHintTrip => 'नाव, उदा. बँकॉक सहल';

  @override
  String events_budgetHint(String symbol) {
    return 'बजेट ($symbol)';
  }

  @override
  String events_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिवस',
      one: '1 दिवस',
    );
    return '$_temp0';
  }

  @override
  String events_daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिवस बाकी',
      one: 'शेवटचा दिवस',
    );
    return '$_temp0';
  }

  @override
  String events_starts(String date) {
    return '$date पासून सुरू';
  }

  @override
  String events_ended(String date) {
    return '$date ला संपले';
  }

  @override
  String get events_tripCurrency => 'सहलीचे चलन';

  @override
  String get events_tripCurrencyHint =>
      'सहलीदरम्यान नवीन खर्च याच चलनात नोंदवले जातील आणि चालू दराने रूपांतरित होतील.';

  @override
  String get events_categories => 'या श्रेणींसाठी सुचवा';

  @override
  String get events_allCategories => 'सर्व';

  @override
  String get events_separate => 'मासिक बजेटपासून वेगळे ठेवा';

  @override
  String get events_separateHint =>
      'या खर्चाचे स्वतःचे बजेट आहे, त्यामुळे ते श्रेणी बजेटमध्ये मोजले जाणार नाही.';

  @override
  String get events_separateNote => 'मासिक श्रेणी बजेटपासून वेगळे.';

  @override
  String events_spentOf(String spent, String budget) {
    return '$budget पैकी $spent';
  }

  @override
  String events_perDayLeft(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पुढील $count दिवस',
      one: 'आज',
    );
    return '$_temp0 $amount/दिवस';
  }

  @override
  String events_over(String amount) {
    return 'बजेटपेक्षा $amount जास्त';
  }

  @override
  String events_projectedOver(String amount) {
    return 'या वेगाने $amount खर्च होतील';
  }

  @override
  String get events_byCategory => 'श्रेणीनुसार';

  @override
  String events_transactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count व्यवहार',
      one: '1 व्यवहार',
    );
    return '$_temp0';
  }

  @override
  String get events_noTransactions =>
      'अजून काही नाही. या काळात जोडलेले खर्च आपोआप टॅग होतील.';

  @override
  String get events_errorName => 'नाव लिहा (40 अक्षरांपर्यंत).';

  @override
  String get events_errorDates =>
      'शेवटची तारीख सुरुवातीनंतर आणि एका वर्षाच्या आत असावी.';

  @override
  String get events_partOf => 'कशाचा भाग';

  @override
  String get events_autoSelected => 'आपोआप निवडले';

  @override
  String get events_none => 'काही नाही';

  @override
  String events_noRate(String code) {
    return '$code चा विनिमय दर अजून उपलब्ध नाही. एकदा इंटरनेटला जोडा, किंवा नेहमीच्या चलनासाठी \'काही नाही\' निवडा.';
  }

  @override
  String get events_dashboardTitle => 'सध्या सुरू आहे';

  @override
  String get envelopes_title => 'पाकीट बजेट';

  @override
  String get envelopes_introTitle => 'प्रत्येक रुपयाला एक काम द्या';

  @override
  String get envelopes_intro1 =>
      'या महिन्याचे उत्पन्न सांगा, मग संपूर्ण रक्कम श्रेणी बजेटमध्ये (पाकिटांत) वाटा, काही उरेपर्यंत.';

  @override
  String get envelopes_intro2 =>
      'पाकिटात उरलेली रक्कम पुढच्या महिन्यात जाते, आणि जास्तीचा खर्चही.';

  @override
  String get envelopes_intro3 =>
      'जास्त खर्च झाला? दुसऱ्या पाकिटातून पैसे हलवा.';

  @override
  String get envelopes_introNote =>
      'तुमची मासिक श्रेणी बजेट वापरली जातात. साप्ताहिक, तिमाही आणि वार्षिक बजेट पाकिटे नाहीत. सुरू असताना रोलओव्हर सेटिंग्जऐवजी वापरले जाते.';

  @override
  String get envelopes_turnOn => 'पाकीट मोड सुरू करा';

  @override
  String get envelopes_turnOff => 'पाकीट मोड बंद करा';

  @override
  String get envelopes_toBeAssigned => 'वाटायचे बाकी';

  @override
  String get envelopes_setIncomePrompt =>
      'सुरू करण्यासाठी या महिन्याचे उत्पन्न टाका.';

  @override
  String get envelopes_allAssigned => 'प्रत्येक रुपयाला काम मिळाले. 🎉';

  @override
  String envelopes_assignRest(String amount) {
    return 'पाकिटांत आणखी $amount वाटा.';
  }

  @override
  String envelopes_overAssigned(String amount) {
    return 'उत्पन्नापेक्षा $amount जास्त वाटले आहे. काही पाकिटे कमी करा.';
  }

  @override
  String envelopes_income(String amount) {
    return 'या महिन्याचे उत्पन्न: $amount';
  }

  @override
  String get envelopes_noIncome => 'उत्पन्न टाकलेले नाही';

  @override
  String get envelopes_setIncome => 'उत्पन्न टाका';

  @override
  String get envelopes_incomeHint =>
      'या महिन्यात मिळणारी रक्कम, उदा. पगार. बदलेपर्यंत पुढील महिन्यांसाठीही लागू.';

  @override
  String get envelopes_editAllocations => 'पाकिटांची रक्कम बदला';

  @override
  String envelopes_overspentWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पाकिटांत',
      one: '1 पाकिटात',
    );
    return '$_temp0 जास्त खर्च झाला. पैसे हलवण्यासाठी टॅप करा.';
  }

  @override
  String get envelopes_noEnvelopes =>
      'अजून मासिक बजेट नाही. बजेट टॅबमध्ये तयार करा; प्रत्येक बजेट एक पाकीट होईल.';

  @override
  String get envelopes_moveMoney => 'पैसे हलवा';

  @override
  String get envelopes_move => 'हलवा';

  @override
  String get envelopes_from => 'कडून';

  @override
  String get envelopes_to => 'मध्ये';

  @override
  String get envelopes_sameEnvelope => 'दोन वेगळी पाकिटे निवडा.';

  @override
  String envelopes_assigned(String amount) {
    return 'वाटले $amount';
  }

  @override
  String envelopes_spent(String amount) {
    return 'खर्च $amount';
  }

  @override
  String envelopes_carried(String amount) {
    return 'मागील $amount';
  }

  @override
  String envelopes_moved(String amount) {
    return 'हलवले $amount';
  }

  @override
  String get envelopes_settingsTile => 'पाकीट बजेट';

  @override
  String get chart_breakdown => 'पैसे कुठे गेले';

  @override
  String get chart_trend => 'मासिक खर्च';

  @override
  String get chart_daily => 'दररोजचा खर्च';

  @override
  String get chart_budgets => 'बजेट';

  @override
  String get chart_thisWeek => 'या आठवड्यात';

  @override
  String get chart_thisMonth => 'या महिन्यात';

  @override
  String get chart_lastMonth => 'मागील महिन्यात';

  @override
  String get chart_lastSixMonths => 'मागील 6 महिने';

  @override
  String get chart_thisYear => 'या वर्षी';

  @override
  String get chart_other => 'इतर';

  @override
  String get wrapped_title => 'वर्षाचा आढावा';

  @override
  String get wrapped_settingsTile => 'वर्षाचा आढावा';

  @override
  String get wrapped_emptyTitle => 'आढाव्यासाठी अजून पुरेसा डेटा नाही';

  @override
  String wrapped_emptyHint(int count) {
    return 'वर्षाच्या आढाव्यासाठी एका वर्षात किमान $count खर्च नोंदवा.';
  }

  @override
  String get wrapped_hideAmounts => 'रक्कम लपवा';

  @override
  String get wrapped_share => 'हे कार्ड शेअर करा';

  @override
  String wrapped_shareText(int year) {
    final intl.NumberFormat yearNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String yearString = yearNumberFormat.format(year);

    return '$yearString मधील माझे पैसे, ExpenseFlow सह';
  }

  @override
  String wrapped_cardHeader(String year) {
    return '$year मधील माझे पैसे';
  }

  @override
  String wrapped_totalHeading(String amount) {
    return 'तुम्ही $amount खर्च केले';
  }

  @override
  String wrapped_transactions(int count) {
    return '$count व्यवहारांमध्ये';
  }

  @override
  String wrapped_perDay(String amount) {
    return 'दररोज साधारण $amount';
  }

  @override
  String wrapped_lessThanLastYear(int percent, String year) {
    return '$year पेक्षा $percent% कमी. छान!';
  }

  @override
  String wrapped_moreThanLastYear(int percent, String year) {
    return '$year पेक्षा $percent% जास्त';
  }

  @override
  String get wrapped_categoriesHeading => 'तुमच्या श्रेणी';

  @override
  String wrapped_topCategory(String category) {
    return '$category पहिल्या क्रमांकावर';
  }

  @override
  String wrapped_topMerchant(String merchant) {
    return 'तुमचे आवडते: $merchant';
  }

  @override
  String wrapped_merchantVisits(int count, String amount) {
    return '$count वेळा, एकूण $amount';
  }

  @override
  String get wrapped_biggestHeading => 'सर्वात मोठा खर्च';

  @override
  String get wrapped_biggest => 'सर्वात मोठा एकच खर्च';

  @override
  String get wrapped_rhythmHeading => 'तुमची लय';

  @override
  String wrapped_busiestMonth(String month) {
    return '$month सर्वाधिक खर्चाचा महिना ठरला';
  }

  @override
  String wrapped_busiestWeekday(String weekday) {
    return 'तुम्ही सर्वाधिक खर्च $weekday ला करता';
  }

  @override
  String wrapped_topPayment(String method) {
    return 'बहुतेक पेमेंट $method ने';
  }

  @override
  String wrapped_noSpendHeading(int count) {
    return '$count विनाखर्च दिवस';
  }

  @override
  String wrapped_longestStreak(int count) {
    return 'सर्वात मोठी मालिका: सलग $count दिवस';
  }

  @override
  String get wrapped_outro => 'पुढचे वर्ष आणखी छान जावो. 🥂';

  @override
  String get receipt_button => 'पावती स्कॅन करा';

  @override
  String get receipt_title => 'पावती स्कॅन करा';

  @override
  String get receipt_privacy =>
      'तुमच्या फोनवरच वाचली जाते. फोटो कधीही अपलोड होत नाही.';

  @override
  String get receipt_camera => 'फोटो काढा';

  @override
  String get receipt_gallery => 'गॅलरीतून निवडा';

  @override
  String get receipt_reading => 'पावती वाचत आहे…';

  @override
  String get receipt_unreadable =>
      'पावती वाचता आली नाही. संपूर्ण बिलाचा सरळ, उजेडातील फोटो काढा.';

  @override
  String get receipt_reviewTitle => 'तपासून पाहा';

  @override
  String get receipt_total => 'एकूण';

  @override
  String get receipt_merchant => 'दुकान';

  @override
  String get receipt_date => 'तारीख';

  @override
  String get receipt_gst => 'GST';

  @override
  String get receipt_notFound => 'सापडले नाही';

  @override
  String receipt_items(int count) {
    return '$count वस्तू';
  }

  @override
  String get receipt_itemsHint =>
      'तुमच्या नसलेल्या वस्तू काढा (उदा. वाटून घेतलेले बिल).';

  @override
  String get receipt_use => 'खर्चात भरा';

  @override
  String receipt_dateChip(String date) {
    return 'तारीख $date (पावतीवरून)';
  }

  @override
  String get groups_settingsTile => 'सामायिक बजेट आणि वाटणी';

  @override
  String get groups_title => 'सामायिक बजेट';

  @override
  String get groups_new => 'नवा ग्रुप';

  @override
  String get groups_create => 'ग्रुप तयार करा';

  @override
  String get groups_join => 'कोडने सामील व्हा';

  @override
  String get groups_joinButton => 'सामील व्हा';

  @override
  String get groups_joinHint => 'एखाद्या सदस्याकडून 6 अक्षरी आमंत्रण कोड घ्या.';

  @override
  String get groups_emptyTitle => 'बजेट सामायिक करा';

  @override
  String get groups_emptyHint =>
      'घरातील किंवा रूममेट्ससोबतचा खर्च एकत्र पाहा आणि बिले योग्य वाटून घ्या.';

  @override
  String get groups_signInNeeded => 'सामायिक बजेटसाठी साइन इन करा';

  @override
  String get groups_signInHint =>
      'ग्रुप सदस्यांमध्ये सिंक होतात, त्यामुळे खाते लागते. तुमचे वैयक्तिक खर्च याच डिव्हाइसवर राहतात.';

  @override
  String get groups_kindHousehold => 'घर';

  @override
  String get groups_kindRoommates => 'रूममेट्स';

  @override
  String get groups_kindTrip => 'सहल';

  @override
  String get groups_kindOther => 'इतर';

  @override
  String get groups_nameHint => 'ग्रुपचे नाव, उदा. फ्लॅट 302';

  @override
  String groups_budgetHint(String symbol) {
    return 'मासिक बजेट ($symbol), ऐच्छिक';
  }

  @override
  String groups_budgetPerMonth(String amount) {
    return '$amount/महिना';
  }

  @override
  String groups_memberCount(int count) {
    return '$count सदस्य';
  }

  @override
  String get groups_errorName => 'ग्रुपला नाव द्या';

  @override
  String get groups_inviteNotFound => 'हा आमंत्रण कोड अस्तित्वात नाही';

  @override
  String get groups_inviteExpired => 'आमंत्रणाची मुदत संपली. नवा कोड मागा.';

  @override
  String get groups_full =>
      'सामील होता आले नाही. ग्रुप भरलेला असू शकतो (20 सदस्य).';

  @override
  String get groups_network => 'सर्व्हरशी जोडता आले नाही. इंटरनेट तपासा.';

  @override
  String get groups_invite => 'सदस्य आमंत्रित करा';

  @override
  String get groups_inviteHint => '7 दिवस वैध. नवा कोड केल्यास जुना रद्द होतो.';

  @override
  String get groups_copy => 'कॉपी';

  @override
  String get groups_share => 'शेअर';

  @override
  String groups_shareText(String group, String code) {
    return 'ExpenseFlow वर \"$group\" मध्ये सामील व्हा: सेटिंग्ज → सामायिक बजेट → कोडने सामील व्हा → $code';
  }

  @override
  String get groups_editBudget => 'मासिक बजेट';

  @override
  String get groups_leave => 'ग्रुप सोडा';

  @override
  String get groups_leaveConfirm =>
      'या ग्रुपचे खर्च तुम्हाला दिसणार नाहीत. तुम्ही शेवटचे सदस्य असल्यास ग्रुप हटवला जाईल.';

  @override
  String get groups_leaveUnsettled => 'सोडण्यापूर्वी हिशोब पूर्ण करा.';

  @override
  String get groups_leaveOwner =>
      'हा ग्रुप तुम्ही तयार केला आहे, त्यामुळे तुम्ही शेवटी सोडू शकता.';

  @override
  String get groups_thisMonth => 'या महिन्यात एकत्र खर्च';

  @override
  String groups_left(String amount) {
    return '$amount बाकी';
  }

  @override
  String groups_overBy(String amount) {
    return '$amount जास्त';
  }

  @override
  String get groups_balances => 'हिशोब';

  @override
  String get groups_settled => 'पूर्ण';

  @override
  String groups_isOwed(String amount) {
    return '$amount येणे';
  }

  @override
  String groups_owes(String amount) {
    return '$amount देणे';
  }

  @override
  String get groups_settleUp => 'हिशोब पूर्ण करा';

  @override
  String groups_pays(String from, String to, String amount) {
    return '$from → $to: $amount';
  }

  @override
  String get groups_record => 'पैसे दिले';

  @override
  String get groups_paymentRecorded => 'पेमेंट नोंदवले';

  @override
  String get groups_payments => 'पेमेंट्स';

  @override
  String groups_paid(String from, String to, String amount) {
    return '$from ने $to ला $amount दिले';
  }

  @override
  String get groups_expenses => 'खर्च';

  @override
  String get groups_noExpenses => 'अजून सामायिक खर्च नाही.';

  @override
  String get groups_addExpense => 'खर्च जोडा';

  @override
  String get groups_expenseHint => 'कशावर? उदा. किराणा';

  @override
  String groups_amountHint(String symbol) {
    return 'रक्कम ($symbol)';
  }

  @override
  String get groups_paidBy => 'कोणी दिले';

  @override
  String groups_paidByName(String name) {
    return '$name ने दिले';
  }

  @override
  String get groups_split => 'वाटणी';

  @override
  String get groups_splitEqual => 'समान';

  @override
  String get groups_splitCustom => 'वेगवेगळी रक्कम';

  @override
  String get groups_category => 'वर्ग';

  @override
  String get groups_addMine => 'माझा वाटा माझ्या खर्चात जोडा';

  @override
  String get groups_addMineHint => 'त्यामुळे वैयक्तिक बजेट अचूक राहते.';

  @override
  String get groups_errorTitle => 'वर्णन टाका';

  @override
  String get groups_errorPayer => 'कोणी दिले ते निवडा';

  @override
  String get groups_errorShares => 'वाट्यांची बेरीज रकमेइतकी असावी';

  @override
  String get groups_you => 'तुम्ही';

  @override
  String groups_yourShare(String amount) {
    return 'तुमचा वाटा $amount';
  }

  @override
  String get chat_report => 'तक्रार करा';

  @override
  String get chat_reportTitle => 'या उत्तराची तक्रार करा';

  @override
  String get chat_reportBody =>
      'तुमचा प्रश्न आणि हे उत्तर तपासणीसाठी ExpenseFlow डेव्हलपरला पाठवले जाईल. तुमच्या डेटामधील इतर काहीही पाठवले जात नाही.';

  @override
  String get chat_reportWrongFigures => 'चुकीची रक्कम किंवा तारीख';

  @override
  String get chat_reportOffensive => 'आक्षेपार्ह किंवा हानिकारक';

  @override
  String get chat_reportAdvice => 'आर्थिक, कर किंवा वैद्यकीय सल्ला देते';

  @override
  String get chat_reportOther => 'दुसरे काही';

  @override
  String get chat_reportSend => 'तक्रार पाठवा';

  @override
  String get chat_reportCancel => 'रद्द करा';

  @override
  String get chat_reportSent => 'धन्यवाद, तुमची तक्रार डेव्हलपरला पाठवली जाईल.';

  @override
  String get chat_reportFailed =>
      'तक्रार पाठवता आली नाही. कृपया पुन्हा प्रयत्न करा.';
}
