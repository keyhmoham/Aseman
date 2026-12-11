import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// Settings: caption of the language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// Settings: follow the device language.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// Settings: help text under the language picker.
  ///
  /// In en, this message translates to:
  /// **'Persian switches the whole app to right-to-left.'**
  String get languageHint;

  /// No description provided for @accountId.
  ///
  /// In en, this message translates to:
  /// **'Account ID'**
  String get accountId;

  /// No description provided for @userOrAdmin.
  ///
  /// In en, this message translates to:
  /// **'user or admin'**
  String get userOrAdmin;

  /// No description provided for @creditsShownToTheUser.
  ///
  /// In en, this message translates to:
  /// **'Credits shown to the user'**
  String get creditsShownToTheUser;

  /// No description provided for @optionalRfc3339Timestamp.
  ///
  /// In en, this message translates to:
  /// **'Optional RFC 3339 timestamp'**
  String get optionalRfc3339Timestamp;

  /// No description provided for @projectId.
  ///
  /// In en, this message translates to:
  /// **'Project ID'**
  String get projectId;

  /// No description provided for @payoutId.
  ///
  /// In en, this message translates to:
  /// **'Payout ID'**
  String get payoutId;

  /// No description provided for @paidOrRejected.
  ///
  /// In en, this message translates to:
  /// **'paid or rejected'**
  String get paidOrRejected;

  /// No description provided for @statusProvisionKeepaliveSleepReplaceOr.
  ///
  /// In en, this message translates to:
  /// **'status, provision, keepalive, sleep, replace or forget_logins'**
  String get statusProvisionKeepaliveSleepReplaceOr;

  /// No description provided for @listReadWriteMkdirDeleteOr.
  ///
  /// In en, this message translates to:
  /// **'list, read, write, mkdir, delete, or preview'**
  String get listReadWriteMkdirDeleteOr;

  /// No description provided for @previewProxyId.
  ///
  /// In en, this message translates to:
  /// **'Preview/proxy ID'**
  String get previewProxyId;

  /// No description provided for @agentOrToolAnApp.
  ///
  /// In en, this message translates to:
  /// **'agent or tool (an app)'**
  String get agentOrToolAnApp;

  /// No description provided for @agentsRunOnTheAgentRuntime.
  ///
  /// In en, this message translates to:
  /// **'Agents run on the agent runtime (harness)'**
  String get agentsRunOnTheAgentRuntime;

  /// No description provided for @jsonListOfSkillObjects.
  ///
  /// In en, this message translates to:
  /// **'JSON list of skill objects'**
  String get jsonListOfSkillObjects;

  /// No description provided for @agentId.
  ///
  /// In en, this message translates to:
  /// **'Agent ID'**
  String get agentId;

  /// No description provided for @partialDescriptorMergeAvatarDescription.
  ///
  /// In en, this message translates to:
  /// **'Partial descriptor merge (avatar, description, …)'**
  String get partialDescriptorMergeAvatarDescription;

  /// No description provided for @agentOrAppId.
  ///
  /// In en, this message translates to:
  /// **'Agent or app ID'**
  String get agentOrAppId;

  /// No description provided for @listingIdOrSupplyBot.
  ///
  /// In en, this message translates to:
  /// **'Listing ID (or supply bot)'**
  String get listingIdOrSupplyBot;

  /// No description provided for @botIdOrSupplyListing.
  ///
  /// In en, this message translates to:
  /// **'Bot ID (or supply listing)'**
  String get botIdOrSupplyListing;

  /// No description provided for @emptyForSharedCredentialsOrUser.
  ///
  /// In en, this message translates to:
  /// **'Empty for shared credentials or user'**
  String get emptyForSharedCredentialsOrUser;

  /// No description provided for @appId.
  ///
  /// In en, this message translates to:
  /// **'App ID'**
  String get appId;

  /// No description provided for @spaceOrCommaSeparatedScopes.
  ///
  /// In en, this message translates to:
  /// **'Space- or comma-separated scopes'**
  String get spaceOrCommaSeparatedScopes;

  /// No description provided for @mcpServerAddressWhenTheApp.
  ///
  /// In en, this message translates to:
  /// **'MCP server address when the app is omitted'**
  String get mcpServerAddressWhenTheApp;

  /// No description provided for @rfc3339Timestamp.
  ///
  /// In en, this message translates to:
  /// **'RFC 3339 timestamp'**
  String get rfc3339Timestamp;

  /// No description provided for @oauthExchangeState.
  ///
  /// In en, this message translates to:
  /// **'OAuth exchange state'**
  String get oauthExchangeState;

  /// No description provided for @offerId.
  ///
  /// In en, this message translates to:
  /// **'Offer ID'**
  String get offerId;

  /// No description provided for @acceptedOrDeclined.
  ///
  /// In en, this message translates to:
  /// **'accepted or declined'**
  String get acceptedOrDeclined;

  /// No description provided for @registeredModuleName.
  ///
  /// In en, this message translates to:
  /// **'Registered module name'**
  String get registeredModuleName;

  /// No description provided for @orANativeModulePath.
  ///
  /// In en, this message translates to:
  /// **'Or a native module path'**
  String get orANativeModulePath;

  /// No description provided for @databaseCacheNetworkFilesystemOrVmm.
  ///
  /// In en, this message translates to:
  /// **'database, cache, network, filesystem, or vmm'**
  String get databaseCacheNetworkFilesystemOrVmm;

  /// No description provided for @dailyTimeForExample0900.
  ///
  /// In en, this message translates to:
  /// **'Daily time, for example 09:00'**
  String get dailyTimeForExample0900;

  /// No description provided for @ianaTimezone.
  ///
  /// In en, this message translates to:
  /// **'IANA timezone'**
  String get ianaTimezone;

  /// No description provided for @accountOrAgentId.
  ///
  /// In en, this message translates to:
  /// **'Account or agent ID'**
  String get accountOrAgentId;

  /// No description provided for @developmentOrProduction.
  ///
  /// In en, this message translates to:
  /// **'development or production'**
  String get developmentOrProduction;

  /// No description provided for @leaveEmptyToCreate.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to create'**
  String get leaveEmptyToCreate;

  /// No description provided for @jsonListOfModelObjects.
  ///
  /// In en, this message translates to:
  /// **'JSON list of model objects'**
  String get jsonListOfModelObjects;

  /// No description provided for @providerId.
  ///
  /// In en, this message translates to:
  /// **'Provider ID'**
  String get providerId;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get editUser;

  /// No description provided for @setUserPassword.
  ///
  /// In en, this message translates to:
  /// **'Set user password'**
  String get setUserPassword;

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get deleteUser;

  /// No description provided for @grantCredits.
  ///
  /// In en, this message translates to:
  /// **'Grant credits'**
  String get grantCredits;

  /// No description provided for @setProjectBudget.
  ///
  /// In en, this message translates to:
  /// **'Set project budget'**
  String get setProjectBudget;

  /// No description provided for @updatePurchaseEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Update purchase environment'**
  String get updatePurchaseEnvironment;

  /// No description provided for @resolvePayout.
  ///
  /// In en, this message translates to:
  /// **'Resolve payout'**
  String get resolvePayout;

  /// No description provided for @deleteProject.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get deleteProject;

  /// No description provided for @computerOperation.
  ///
  /// In en, this message translates to:
  /// **'Computer operation'**
  String get computerOperation;

  /// No description provided for @workspaceFile.
  ///
  /// In en, this message translates to:
  /// **'Workspace file'**
  String get workspaceFile;

  /// No description provided for @publishAPreview.
  ///
  /// In en, this message translates to:
  /// **'Publish a preview'**
  String get publishAPreview;

  /// No description provided for @createAgent.
  ///
  /// In en, this message translates to:
  /// **'Create agent'**
  String get createAgent;

  /// No description provided for @editAgent.
  ///
  /// In en, this message translates to:
  /// **'Edit agent'**
  String get editAgent;

  /// No description provided for @deleteAgent.
  ///
  /// In en, this message translates to:
  /// **'Delete agent'**
  String get deleteAgent;

  /// No description provided for @publishMarketplaceListing.
  ///
  /// In en, this message translates to:
  /// **'Publish marketplace listing'**
  String get publishMarketplaceListing;

  /// No description provided for @approveListing.
  ///
  /// In en, this message translates to:
  /// **'Approve listing'**
  String get approveListing;

  /// No description provided for @denyListing.
  ///
  /// In en, this message translates to:
  /// **'Deny listing'**
  String get denyListing;

  /// No description provided for @unpublishListing.
  ///
  /// In en, this message translates to:
  /// **'Unpublish listing'**
  String get unpublishListing;

  /// No description provided for @addAnApp.
  ///
  /// In en, this message translates to:
  /// **'Add an app'**
  String get addAnApp;

  /// No description provided for @editApp.
  ///
  /// In en, this message translates to:
  /// **'Edit app'**
  String get editApp;

  /// No description provided for @deleteApp.
  ///
  /// In en, this message translates to:
  /// **'Delete app'**
  String get deleteApp;

  /// No description provided for @configureAppSignIn.
  ///
  /// In en, this message translates to:
  /// **'Configure app sign-in'**
  String get configureAppSignIn;

  /// No description provided for @connectAnApp.
  ///
  /// In en, this message translates to:
  /// **'Connect an app'**
  String get connectAnApp;

  /// No description provided for @confirmCreditPurchase.
  ///
  /// In en, this message translates to:
  /// **'Confirm credit purchase'**
  String get confirmCreditPurchase;

  /// No description provided for @requestPayout.
  ///
  /// In en, this message translates to:
  /// **'Request payout'**
  String get requestPayout;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @createRoutine.
  ///
  /// In en, this message translates to:
  /// **'Create routine'**
  String get createRoutine;

  /// No description provided for @editRoutine.
  ///
  /// In en, this message translates to:
  /// **'Edit routine'**
  String get editRoutine;

  /// No description provided for @updateThisPersonSIdentityRole.
  ///
  /// In en, this message translates to:
  /// **'Update this person’s identity, role, and access.'**
  String get updateThisPersonSIdentityRole;

  /// No description provided for @addExpiringOrPermanentCreditsTo.
  ///
  /// In en, this message translates to:
  /// **'Add expiring or permanent credits to this wallet.'**
  String get addExpiringOrPermanentCreditsTo;

  /// No description provided for @setTheMaximumCreditsThisProject.
  ///
  /// In en, this message translates to:
  /// **'Set the maximum credits this project may spend.'**
  String get setTheMaximumCreditsThisProject;

  /// No description provided for @recordTheExternalPaymentConfirmationOr.
  ///
  /// In en, this message translates to:
  /// **'Record the external payment confirmation or return the reserved funds.'**
  String get recordTheExternalPaymentConfirmationOr;

  /// No description provided for @chooseTheModelPublicDetailsPrice.
  ///
  /// In en, this message translates to:
  /// **'Choose the model, public details, price, and working instructions.'**
  String get chooseTheModelPublicDetailsPrice;

  /// No description provided for @updateTheAgentSModelPrice.
  ///
  /// In en, this message translates to:
  /// **'Update the agent’s model, price, and instructions.'**
  String get updateTheAgentSModelPrice;

  /// No description provided for @setHowThisItemAppearsAnd.
  ///
  /// In en, this message translates to:
  /// **'Set how this item appears and what it costs in the market.'**
  String get setHowThisItemAppearsAnd;

  /// No description provided for @connectAnAppSMcpServer.
  ///
  /// In en, this message translates to:
  /// **'Connect an app\'\'s MCP server and its shared credentials.'**
  String get connectAnAppSMcpServer;

  /// No description provided for @publishASandboxPortBehindA.
  ///
  /// In en, this message translates to:
  /// **'Publish a sandbox port behind a secure project preview link.'**
  String get publishASandboxPortBehindA;

  /// No description provided for @theRequestedAmountIsReservedUntil.
  ///
  /// In en, this message translates to:
  /// **'The requested amount is reserved until an operator resolves it.'**
  String get theRequestedAmountIsReservedUntil;

  /// No description provided for @thisPermanentlyRemovesYourAccountAnd.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your account and access.'**
  String get thisPermanentlyRemovesYourAccountAnd;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// No description provided for @agentOrApp.
  ///
  /// In en, this message translates to:
  /// **'Agent or app'**
  String get agentOrApp;

  /// No description provided for @listing.
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get listing;

  /// No description provided for @payout.
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get payout;

  /// No description provided for @externalProviderConfirmationReference.
  ///
  /// In en, this message translates to:
  /// **'External provider confirmation reference'**
  String get externalProviderConfirmationReference;

  /// No description provided for @resolutionId.
  ///
  /// In en, this message translates to:
  /// **'Resolution id'**
  String get resolutionId;

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get apiKey;

  /// No description provided for @clientId.
  ///
  /// In en, this message translates to:
  /// **'Client id'**
  String get clientId;

  /// No description provided for @clientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get clientSecret;

  /// No description provided for @baseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get baseUrl;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// No description provided for @creditsPerMinute.
  ///
  /// In en, this message translates to:
  /// **'Credits per minute'**
  String get creditsPerMinute;

  /// No description provided for @maximumTokens.
  ///
  /// In en, this message translates to:
  /// **'Maximum tokens'**
  String get maximumTokens;

  /// No description provided for @maximumTurns.
  ///
  /// In en, this message translates to:
  /// **'Maximum turns'**
  String get maximumTurns;

  /// No description provided for @allowedAppsAndFunctions.
  ///
  /// In en, this message translates to:
  /// **'Allowed apps and functions'**
  String get allowedAppsAndFunctions;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @expiresAt.
  ///
  /// In en, this message translates to:
  /// **'Expires at'**
  String get expiresAt;

  /// No description provided for @profileLocation.
  ///
  /// In en, this message translates to:
  /// **'Profile location'**
  String get profileLocation;

  /// No description provided for @field.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get field;

  /// No description provided for @checkTheForm.
  ///
  /// In en, this message translates to:
  /// **'Check the form: {error}'**
  String checkTheForm(Object error);

  /// No description provided for @fillIn.
  ///
  /// In en, this message translates to:
  /// **'Fill in: {value}'**
  String fillIn(Object value);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @iUnderstandThisCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'I understand this cannot be undone'**
  String get iUnderstandThisCannotBeUndone;

  /// No description provided for @runsEveryDayAtThisTime.
  ///
  /// In en, this message translates to:
  /// **'Runs every day at this time.'**
  String get runsEveryDayAtThisTime;

  /// No description provided for @notDaily.
  ///
  /// In en, this message translates to:
  /// **'Not daily'**
  String get notDaily;

  /// No description provided for @pickATime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get pickATime;

  /// No description provided for @howMany.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get howMany;

  /// No description provided for @advancedJson.
  ///
  /// In en, this message translates to:
  /// **'Advanced: JSON'**
  String get advancedJson;

  /// No description provided for @useAJsonObject.
  ///
  /// In en, this message translates to:
  /// **'Use a JSON object'**
  String get useAJsonObject;

  /// No description provided for @useAJsonList.
  ///
  /// In en, this message translates to:
  /// **'Use a JSON list'**
  String get useAJsonList;

  /// No description provided for @notValidJson.
  ///
  /// In en, this message translates to:
  /// **'Not valid JSON'**
  String get notValidJson;

  /// No description provided for @enterAWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get enterAWholeNumber;

  /// No description provided for @enterANumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get enterANumber;

  /// No description provided for @enterAValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get enterAValidEmailAddress;

  /// No description provided for @noRecordsReturned.
  ///
  /// In en, this message translates to:
  /// **'No records returned.'**
  String get noRecordsReturned;

  /// No description provided for @noRecords.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get noRecords;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item {value}'**
  String item(Object value);

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @closeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Close notifications'**
  String get closeNotifications;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @mentionsRepliesAndUpdates.
  ///
  /// In en, this message translates to:
  /// **'Mentions, replies and updates'**
  String get mentionsRepliesAndUpdates;

  /// No description provided for @projectInvitationsWaitingOnYou.
  ///
  /// In en, this message translates to:
  /// **'Project invitations waiting on you'**
  String get projectInvitationsWaitingOnYou;

  /// No description provided for @couldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get couldNotLoad;

  /// No description provided for @notificationsCouldNotBeLoadedTry.
  ///
  /// In en, this message translates to:
  /// **'Notifications could not be loaded. Try again shortly.'**
  String get notificationsCouldNotBeLoadedTry;

  /// No description provided for @youReAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'\'re all caught up'**
  String get youReAllCaughtUp;

  /// No description provided for @newMentionsInvitesAndRepliesWill.
  ///
  /// In en, this message translates to:
  /// **'New mentions, invites, and replies will show up here.'**
  String get newMentionsInvitesAndRepliesWill;

  /// No description provided for @invitationsCouldNotBeLoadedTry.
  ///
  /// In en, this message translates to:
  /// **'Invitations could not be loaded. Try again shortly.'**
  String get invitationsCouldNotBeLoadedTry;

  /// No description provided for @noInvitations.
  ///
  /// In en, this message translates to:
  /// **'No invitations'**
  String get noInvitations;

  /// No description provided for @newProjectInvitationsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'New project invitations will appear here.'**
  String get newProjectInvitationsWillAppearHere;

  /// No description provided for @invitedBy.
  ///
  /// In en, this message translates to:
  /// **'Invited by @{handle} · {date}'**
  String invitedBy(Object handle, Object date);

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @closePanel.
  ///
  /// In en, this message translates to:
  /// **'Close panel'**
  String get closePanel;

  /// No description provided for @exactValue.
  ///
  /// In en, this message translates to:
  /// **'Exact value'**
  String get exactValue;

  /// No description provided for @setLabel.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setLabel;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get less;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add {toLowerCase}'**
  String add(Object toLowerCase);

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @useAtLeast8Characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get useAtLeast8Characters;

  /// No description provided for @showLabel.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showLabel;

  /// No description provided for @hideLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideLabel;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @generateStrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Generate strong password'**
  String get generateStrongPassword;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @pickADate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickADate;

  /// No description provided for @lapsesOn.
  ///
  /// In en, this message translates to:
  /// **'Lapses on {value}'**
  String lapsesOn(Object value);

  /// No description provided for @typeAndPressEnter.
  ///
  /// In en, this message translates to:
  /// **'Type and press Enter'**
  String get typeAndPressEnter;

  /// No description provided for @add2.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add2;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @pictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get pictures;

  /// No description provided for @uploadAPicture.
  ///
  /// In en, this message translates to:
  /// **'Upload a picture'**
  String get uploadAPicture;

  /// No description provided for @uploadANewPicture.
  ///
  /// In en, this message translates to:
  /// **'Upload a new picture'**
  String get uploadANewPicture;

  /// No description provided for @pngJpegGifOrWebpUp.
  ///
  /// In en, this message translates to:
  /// **'PNG, JPEG, GIF or WebP, up to 5 MB'**
  String get pngJpegGifOrWebpUp;

  /// No description provided for @removeThe.
  ///
  /// In en, this message translates to:
  /// **'Remove the {subject}'**
  String removeThe(Object subject);

  /// No description provided for @thePictureCouldNotBeOpened.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be opened: {e}'**
  String thePictureCouldNotBeOpened(Object e);

  /// No description provided for @isLargerThan5Mb.
  ///
  /// In en, this message translates to:
  /// **'{name} is larger than 5 MB.'**
  String isLargerThan5Mb(Object name);

  /// No description provided for @theCouldNotBeChanged.
  ///
  /// In en, this message translates to:
  /// **'The {subject} could not be changed: {e}'**
  String theCouldNotBeChanged(Object subject, Object e);

  /// No description provided for @theWasRemoved.
  ///
  /// In en, this message translates to:
  /// **'The {subject} was removed.'**
  String theWasRemoved(Object subject);

  /// No description provided for @theWasChanged.
  ///
  /// In en, this message translates to:
  /// **'The {subject} was changed.'**
  String theWasChanged(Object subject);

  /// No description provided for @changeThe.
  ///
  /// In en, this message translates to:
  /// **'Change the {subject}'**
  String changeThe(Object subject);

  /// No description provided for @yourProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get yourProfile;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @libraryLabel.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryLabel;

  /// No description provided for @workspaceHome.
  ///
  /// In en, this message translates to:
  /// **'Workspace home'**
  String get workspaceHome;

  /// No description provided for @spaceFeed.
  ///
  /// In en, this message translates to:
  /// **'Space feed'**
  String get spaceFeed;

  /// No description provided for @widgetsWindows.
  ///
  /// In en, this message translates to:
  /// **'Widgets & windows'**
  String get widgetsWindows;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @spaces.
  ///
  /// In en, this message translates to:
  /// **'Spaces'**
  String get spaces;

  /// No description provided for @switchWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Switch workspace'**
  String get switchWorkspace;

  /// No description provided for @openAWorkspaceOrStartA.
  ///
  /// In en, this message translates to:
  /// **'Open a workspace or start a new one'**
  String get openAWorkspaceOrStartA;

  /// No description provided for @driftBetweenRoomsDesksAndFeeds.
  ///
  /// In en, this message translates to:
  /// **'Drift between rooms, desks and feeds'**
  String get driftBetweenRoomsDesksAndFeeds;

  /// No description provided for @searchWorkspaces.
  ///
  /// In en, this message translates to:
  /// **'Search workspaces…'**
  String get searchWorkspaces;

  /// No description provided for @yourFeed.
  ///
  /// In en, this message translates to:
  /// **'Your feed'**
  String get yourFeed;

  /// No description provided for @settingsFor.
  ///
  /// In en, this message translates to:
  /// **'Settings for {name}'**
  String settingsFor(Object name);

  /// No description provided for @homeFeed.
  ///
  /// In en, this message translates to:
  /// **'home feed'**
  String get homeFeed;

  /// No description provided for @roomsYouReHere.
  ///
  /// In en, this message translates to:
  /// **'{value} rooms · You\'\'re here'**
  String roomsYouReHere(Object value);

  /// No description provided for @newWorkspace.
  ///
  /// In en, this message translates to:
  /// **'New workspace'**
  String get newWorkspace;

  /// No description provided for @openAPortal.
  ///
  /// In en, this message translates to:
  /// **'Open a portal'**
  String get openAPortal;

  /// No description provided for @createFailed.
  ///
  /// In en, this message translates to:
  /// **'Create failed: {e}'**
  String createFailed(Object e);

  /// No description provided for @workspaceName.
  ///
  /// In en, this message translates to:
  /// **'Workspace name'**
  String get workspaceName;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @accountIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Account id copied'**
  String get accountIdCopied;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed: {e}'**
  String updateFailed(Object e);

  /// No description provided for @publishFailed.
  ///
  /// In en, this message translates to:
  /// **'Publish failed: {e}'**
  String publishFailed(Object e);

  /// No description provided for @profilePicture.
  ///
  /// In en, this message translates to:
  /// **'profile picture'**
  String get profilePicture;

  /// No description provided for @shareAThesisChartOrSignal.
  ///
  /// In en, this message translates to:
  /// **'Share a thesis, chart or signal…'**
  String get shareAThesisChartOrSignal;

  /// No description provided for @chart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get chart;

  /// No description provided for @media.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get media;

  /// No description provided for @ticker.
  ///
  /// In en, this message translates to:
  /// **'Ticker'**
  String get ticker;

  /// No description provided for @publishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing…'**
  String get publishing;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @yourPosts.
  ///
  /// In en, this message translates to:
  /// **'Your posts'**
  String get yourPosts;

  /// No description provided for @signalStream.
  ///
  /// In en, this message translates to:
  /// **'Signal stream'**
  String get signalStream;

  /// No description provided for @yourPublishedPosts.
  ///
  /// In en, this message translates to:
  /// **'Your published posts'**
  String get yourPublishedPosts;

  /// No description provided for @filterPosts.
  ///
  /// In en, this message translates to:
  /// **'Filter posts'**
  String get filterPosts;

  /// No description provided for @noPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get noPostsYet;

  /// No description provided for @publishYourFirstSignalAbove.
  ///
  /// In en, this message translates to:
  /// **'Publish your first signal above.'**
  String get publishYourFirstSignalAbove;

  /// No description provided for @shareProfile.
  ///
  /// In en, this message translates to:
  /// **'Share profile'**
  String get shareProfile;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @posts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get posts;

  /// No description provided for @bots.
  ///
  /// In en, this message translates to:
  /// **'Bots'**
  String get bots;

  /// No description provided for @credits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get credits;

  /// No description provided for @workspaces.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get workspaces;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @couldnTOpen.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open: {e}'**
  String couldnTOpen(Object e);

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @decillionStore.
  ///
  /// In en, this message translates to:
  /// **'Decillion Store'**
  String get decillionStore;

  /// No description provided for @agentsAppsAndThemesInOne.
  ///
  /// In en, this message translates to:
  /// **'Agents, apps, and themes in one storefront'**
  String get agentsAppsAndThemesInOne;

  /// No description provided for @myBots.
  ///
  /// In en, this message translates to:
  /// **'My bots'**
  String get myBots;

  /// No description provided for @market.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get market;

  /// No description provided for @themes.
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get themes;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @balanceUsage.
  ///
  /// In en, this message translates to:
  /// **'Balance · Usage'**
  String get balanceUsage;

  /// No description provided for @creditsPurchasesAndWhatEachProject.
  ///
  /// In en, this message translates to:
  /// **'Credits, purchases and what each project spent'**
  String get creditsPurchasesAndWhatEachProject;

  /// No description provided for @topUp.
  ///
  /// In en, this message translates to:
  /// **'Top up'**
  String get topUp;

  /// No description provided for @usage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get usage;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// No description provided for @developerApi.
  ///
  /// In en, this message translates to:
  /// **'Developer API'**
  String get developerApi;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin console'**
  String get adminConsole;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @signedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get signedOut;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @creditsAvailable.
  ///
  /// In en, this message translates to:
  /// **'{available} credits available'**
  String creditsAvailable(Object available);

  /// No description provided for @customizeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Customize avatar'**
  String get customizeAvatar;

  /// No description provided for @allowedAndAlwaysAllowedFromNow.
  ///
  /// In en, this message translates to:
  /// **'Allowed, and always allowed from now on'**
  String get allowedAndAlwaysAllowedFromNow;

  /// No description provided for @allowedOnce.
  ///
  /// In en, this message translates to:
  /// **'Allowed once'**
  String get allowedOnce;

  /// No description provided for @refused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get refused;

  /// No description provided for @noAnswerInTimeNotDone.
  ///
  /// In en, this message translates to:
  /// **'No answer in time: not done'**
  String get noAnswerInTimeNotDone;

  /// No description provided for @canceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get canceled;

  /// No description provided for @allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @needsYou.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get needsYou;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To '**
  String get to;

  /// No description provided for @askedByTheRule.
  ///
  /// In en, this message translates to:
  /// **'Asked by the rule {rule}'**
  String askedByTheRule(Object rule);

  /// No description provided for @waitingOnThePersonThisAgent.
  ///
  /// In en, this message translates to:
  /// **'Waiting on the person this agent works for.'**
  String get waitingOnThePersonThisAgent;

  /// No description provided for @allowOnce.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get allowOnce;

  /// No description provided for @alwaysAllow.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get alwaysAllow;

  /// No description provided for @refuse.
  ///
  /// In en, this message translates to:
  /// **'Refuse'**
  String get refuse;

  /// No description provided for @forLabel.
  ///
  /// In en, this message translates to:
  /// **'For {site}'**
  String forLabel(Object site);

  /// No description provided for @declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get declined;

  /// No description provided for @openThisConversationInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Open this conversation in the app to answer.'**
  String get openThisConversationInTheApp;

  /// No description provided for @theAgentNeverSeesItIt.
  ///
  /// In en, this message translates to:
  /// **'The agent never sees it: it is sealed in this node\'\'s vault.'**
  String get theAgentNeverSeesItIt;

  /// No description provided for @yourTurnOnTheProjectComputer.
  ///
  /// In en, this message translates to:
  /// **'Your turn on the project computer'**
  String get yourTurnOnTheProjectComputer;

  /// No description provided for @youHaveIt.
  ///
  /// In en, this message translates to:
  /// **'You have it'**
  String get youHaveIt;

  /// No description provided for @handedBack.
  ///
  /// In en, this message translates to:
  /// **'Handed back'**
  String get handedBack;

  /// No description provided for @openThisProjectInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Open this project in the app to take over.'**
  String get openThisProjectInTheApp;

  /// No description provided for @whatYouDidOptional.
  ///
  /// In en, this message translates to:
  /// **'What you did (optional)'**
  String get whatYouDidOptional;

  /// No description provided for @handBackToTheAgents.
  ///
  /// In en, this message translates to:
  /// **'Hand back to the agents'**
  String get handBackToTheAgents;

  /// No description provided for @openComputer.
  ///
  /// In en, this message translates to:
  /// **'Open computer'**
  String get openComputer;

  /// No description provided for @theAgentsContinue.
  ///
  /// In en, this message translates to:
  /// **'The agents continue.'**
  String get theAgentsContinue;

  /// No description provided for @takeControl.
  ///
  /// In en, this message translates to:
  /// **'Take control'**
  String get takeControl;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @seeItInTasks.
  ///
  /// In en, this message translates to:
  /// **'See it in Tasks'**
  String get seeItInTasks;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @openThisConversationInTheApp2.
  ///
  /// In en, this message translates to:
  /// **'Open this conversation in the app to sign in.'**
  String get openThisConversationInTheApp2;

  /// No description provided for @nothingToShow.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show'**
  String get nothingToShow;

  /// No description provided for @stat.
  ///
  /// In en, this message translates to:
  /// **'Stat'**
  String get stat;

  /// No description provided for @card.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get card;

  /// No description provided for @gauge.
  ///
  /// In en, this message translates to:
  /// **'Gauge'**
  String get gauge;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @sparkline.
  ///
  /// In en, this message translates to:
  /// **'Sparkline'**
  String get sparkline;

  /// No description provided for @section.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get section;

  /// No description provided for @callout.
  ///
  /// In en, this message translates to:
  /// **'Callout'**
  String get callout;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @choices.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get choices;

  /// No description provided for @form.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get form;

  /// No description provided for @approval.
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get approval;

  /// No description provided for @secret.
  ///
  /// In en, this message translates to:
  /// **'Secret'**
  String get secret;

  /// No description provided for @handover.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get handover;

  /// No description provided for @suggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get suggestion;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @suggestedReplies.
  ///
  /// In en, this message translates to:
  /// **'Suggested replies'**
  String get suggestedReplies;

  /// No description provided for @aQuestion.
  ///
  /// In en, this message translates to:
  /// **'A question'**
  String get aQuestion;

  /// No description provided for @yourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get yourAnswer;

  /// No description provided for @orWriteAnAnswer.
  ///
  /// In en, this message translates to:
  /// **'Or write an answer'**
  String get orWriteAnAnswer;

  /// No description provided for @sendAnswer.
  ///
  /// In en, this message translates to:
  /// **'Send answer'**
  String get sendAnswer;

  /// No description provided for @onlyPeopleWhoCanWriteHere.
  ///
  /// In en, this message translates to:
  /// **'Only people who can write here can answer.'**
  String get onlyPeopleWhoCanWriteHere;

  /// No description provided for @chooseOne.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get chooseOne;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue?'**
  String get continueLabel;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @aFewDetails.
  ///
  /// In en, this message translates to:
  /// **'A few details'**
  String get aFewDetails;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @youAnswered.
  ///
  /// In en, this message translates to:
  /// **'You answered'**
  String get youAnswered;

  /// No description provided for @buildingACard.
  ///
  /// In en, this message translates to:
  /// **'Building a card'**
  String get buildingACard;

  /// No description provided for @couldNotRefresh.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh: {e}'**
  String couldNotRefresh(Object e);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String delete(Object name);

  /// No description provided for @agentsUsingThisProviderFallBack.
  ///
  /// In en, this message translates to:
  /// **'Agents using this provider fall back to the default provider.'**
  String get agentsUsingThisProviderFallBack;

  /// No description provided for @delete2.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete2;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {e}'**
  String deleteFailed(Object e);

  /// No description provided for @couldNotUpdateProvider.
  ///
  /// In en, this message translates to:
  /// **'Could not update provider: {error}'**
  String couldNotUpdateProvider(Object error);

  /// No description provided for @couldNotLoadProviders.
  ///
  /// In en, this message translates to:
  /// **'Could not load providers'**
  String get couldNotLoadProviders;

  /// No description provided for @providers.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get providers;

  /// No description provided for @models.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get models;

  /// No description provided for @pricesAreSetUnderModels.
  ///
  /// In en, this message translates to:
  /// **'Prices are set under Models'**
  String get pricesAreSetUnderModels;

  /// No description provided for @missingKeys.
  ///
  /// In en, this message translates to:
  /// **'Missing keys'**
  String get missingKeys;

  /// No description provided for @agentsCannotUseThese.
  ///
  /// In en, this message translates to:
  /// **'Agents cannot use these'**
  String get agentsCannotUseThese;

  /// No description provided for @everyKeyIsSet.
  ///
  /// In en, this message translates to:
  /// **'Every key is set'**
  String get everyKeyIsSet;

  /// No description provided for @agentsRunOnTheseProvidersToken.
  ///
  /// In en, this message translates to:
  /// **'Agents run on these providers. Token usage is charged to the agent’s users at each model’s price and paid to your wallet.'**
  String get agentsRunOnTheseProvidersToken;

  /// No description provided for @addProvider.
  ///
  /// In en, this message translates to:
  /// **'Add provider'**
  String get addProvider;

  /// No description provided for @noProvidersYet.
  ///
  /// In en, this message translates to:
  /// **'No providers yet'**
  String get noProvidersYet;

  /// No description provided for @agentsNeedAnEnabledProviderWith.
  ///
  /// In en, this message translates to:
  /// **'Agents need an enabled provider with an API key.'**
  String get agentsNeedAnEnabledProviderWith;

  /// No description provided for @endpoint.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get endpoint;

  /// No description provided for @missing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get missing;

  /// No description provided for @makeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make default'**
  String get makeDefault;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {e}'**
  String saveFailed(Object e);

  /// No description provided for @editLlmProvider.
  ///
  /// In en, this message translates to:
  /// **'Edit LLM provider'**
  String get editLlmProvider;

  /// No description provided for @addLlmProvider.
  ///
  /// In en, this message translates to:
  /// **'Add LLM provider'**
  String get addLlmProvider;

  /// No description provided for @provider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get provider;

  /// No description provided for @baseUrlOpenaiCompatible.
  ///
  /// In en, this message translates to:
  /// **'Base URL (OpenAI-compatible)'**
  String get baseUrlOpenaiCompatible;

  /// No description provided for @leaveEmptyToKeep.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep {keyPreview}'**
  String leaveEmptyToKeep(Object keyPreview);

  /// No description provided for @pasteTheProviderApiKey.
  ///
  /// In en, this message translates to:
  /// **'Paste the provider API key'**
  String get pasteTheProviderApiKey;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @agentsCanRunOnThisProvider.
  ///
  /// In en, this message translates to:
  /// **'Agents can run on this provider.'**
  String get agentsCanRunOnThisProvider;

  /// No description provided for @defaultProvider.
  ///
  /// In en, this message translates to:
  /// **'Default provider'**
  String get defaultProvider;

  /// No description provided for @usedByAgentsCreatedWithoutAn.
  ///
  /// In en, this message translates to:
  /// **'Used by agents created without an explicit provider.'**
  String get usedByAgentsCreatedWithoutAn;

  /// No description provided for @modelsAndTokenPricesCreditsPer.
  ///
  /// In en, this message translates to:
  /// **'Models and token prices (credits per 1M tokens)'**
  String get modelsAndTokenPricesCreditsPer;

  /// No description provided for @modelId.
  ///
  /// In en, this message translates to:
  /// **'Model id'**
  String get modelId;

  /// No description provided for @eGGpt54.
  ///
  /// In en, this message translates to:
  /// **'e.g. gpt-5.4'**
  String get eGGpt54;

  /// No description provided for @inputPrice.
  ///
  /// In en, this message translates to:
  /// **'Input price'**
  String get inputPrice;

  /// No description provided for @outputPrice.
  ///
  /// In en, this message translates to:
  /// **'Output price'**
  String get outputPrice;

  /// No description provided for @removeModel.
  ///
  /// In en, this message translates to:
  /// **'Remove model'**
  String get removeModel;

  /// No description provided for @addModel.
  ///
  /// In en, this message translates to:
  /// **'Add model'**
  String get addModel;

  /// No description provided for @imageGenerationOptional.
  ///
  /// In en, this message translates to:
  /// **'Image generation (optional)'**
  String get imageGenerationOptional;

  /// No description provided for @imageModel.
  ///
  /// In en, this message translates to:
  /// **'Image model'**
  String get imageModel;

  /// No description provided for @eGGptImage1.
  ///
  /// In en, this message translates to:
  /// **'e.g. gpt-image-1'**
  String get eGGptImage1;

  /// No description provided for @creditsImage.
  ///
  /// In en, this message translates to:
  /// **'Credits / image'**
  String get creditsImage;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @letAgentsUsePeopleSOwn.
  ///
  /// In en, this message translates to:
  /// **'Let agents use people\'\'s own computers?'**
  String get letAgentsUsePeopleSOwn;

  /// No description provided for @peopleCouldThenConnectTheirComputer.
  ///
  /// In en, this message translates to:
  /// **'People could then connect their computer through the desktop app and let their agents run commands and change files in folders they share there. Every command and write is still decided by the policy and confirmed on the computer, but this reaches outside the project computers. Turn it on only if your organization accepts that.'**
  String get peopleCouldThenConnectTheirComputer;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @hostAccess.
  ///
  /// In en, this message translates to:
  /// **'Host access'**
  String get hostAccess;

  /// No description provided for @byDefaultAgentsWorkOnlyOn.
  ///
  /// In en, this message translates to:
  /// **'By default agents work only on project computers. Letting them reach people’s own computers through the desktop app is the highest access this node can give.'**
  String get byDefaultAgentsWorkOnlyOn;

  /// No description provided for @agentsMayUsePeopleSOwn.
  ///
  /// In en, this message translates to:
  /// **'Agents may use people’s own computers'**
  String get agentsMayUsePeopleSOwn;

  /// No description provided for @onComputersConnectedTurningItOff.
  ///
  /// In en, this message translates to:
  /// **'On · {connected} computers connected. Turning it off disconnects them all.'**
  String onComputersConnectedTurningItOff(Object connected);

  /// No description provided for @offTheDefaultAgentsStayOn.
  ///
  /// In en, this message translates to:
  /// **'Off (the default). Agents stay on project computers only.'**
  String get offTheDefaultAgentsStayOn;

  /// No description provided for @peopleConnectTheirOwnGmailAnd.
  ///
  /// In en, this message translates to:
  /// **'People connect their own Gmail and Calendar with this OAuth client. Their agents read for triage and the morning brief, draft replies and ask before sending.'**
  String get peopleConnectTheirOwnGmailAnd;

  /// No description provided for @talkingToAFakeGoogleDecillion.
  ///
  /// In en, this message translates to:
  /// **'Talking to a fake Google (DECILLION_FAKE_GOOGLE_URL): for development only.'**
  String get talkingToAFakeGoogleDecillion;

  /// No description provided for @authorizedRedirectUriAddItTo.
  ///
  /// In en, this message translates to:
  /// **'Authorized redirect URI (add it to the OAuth client)'**
  String get authorizedRedirectUriAddItTo;

  /// No description provided for @scopes.
  ///
  /// In en, this message translates to:
  /// **'Scopes'**
  String get scopes;

  /// No description provided for @offerGoogleToPeople.
  ///
  /// In en, this message translates to:
  /// **'Offer Google to people'**
  String get offerGoogleToPeople;

  /// No description provided for @shownInAppsSoPeopleCan.
  ///
  /// In en, this message translates to:
  /// **'Shown in Apps so people can connect their account.'**
  String get shownInAppsSoPeopleCan;

  /// No description provided for @hiddenUntilYouTurnItOn.
  ///
  /// In en, this message translates to:
  /// **'Hidden until you turn it on and save a client.'**
  String get hiddenUntilYouTurnItOn;

  /// No description provided for @clientId2.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get clientId2;

  /// No description provided for @savedLeaveEmptyToKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Saved. Leave empty to keep it.'**
  String get savedLeaveEmptyToKeepIt;

  /// No description provided for @saveGoogle.
  ///
  /// In en, this message translates to:
  /// **'Save Google'**
  String get saveGoogle;

  /// No description provided for @peopleLinkTheirTelegramSlackTeams.
  ///
  /// In en, this message translates to:
  /// **'People link their Telegram, Slack, Teams or phone number in Settings → Connections, then talk to their agents, answer approvals and get their brief there.'**
  String get peopleLinkTheirTelegramSlackTeams;

  /// No description provided for @theBotIsSetUpIn.
  ///
  /// In en, this message translates to:
  /// **'The bot @{app_id} is set up in the node\'\'s environment.'**
  String theBotIsSetUpIn(Object app_id);

  /// No description provided for @setDecillionTelegramBotTokenDecillion.
  ///
  /// In en, this message translates to:
  /// **'Set DECILLION_TELEGRAM_BOT_TOKEN, DECILLION_TELEGRAM_BOT_USERNAME and DECILLION_TELEGRAM_WEBHOOK_SECRET on the node to offer Telegram.'**
  String get setDecillionTelegramBotTokenDecillion;

  /// No description provided for @onLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel;

  /// No description provided for @peopleCanLinkThisChannel.
  ///
  /// In en, this message translates to:
  /// **'People can link this channel.'**
  String get peopleCanLinkThisChannel;

  /// No description provided for @notOfferedUntilYouTurnIt.
  ///
  /// In en, this message translates to:
  /// **'Not offered until you turn it on and save.'**
  String get notOfferedUntilYouTurnIt;

  /// No description provided for @eventSubscriptionsUrl.
  ///
  /// In en, this message translates to:
  /// **'Event subscriptions URL'**
  String get eventSubscriptionsUrl;

  /// No description provided for @interactivityUrl.
  ///
  /// In en, this message translates to:
  /// **'Interactivity URL'**
  String get interactivityUrl;

  /// No description provided for @messagingEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Messaging endpoint'**
  String get messagingEndpoint;

  /// No description provided for @incomingMessageWebhook.
  ///
  /// In en, this message translates to:
  /// **'Incoming message webhook'**
  String get incomingMessageWebhook;

  /// No description provided for @save2.
  ///
  /// In en, this message translates to:
  /// **'Save {value}'**
  String save2(Object value);

  /// No description provided for @connectorHubsAreNotOnThis.
  ///
  /// In en, this message translates to:
  /// **'Connector hubs are not on this Decillion API'**
  String get connectorHubsAreNotOnThis;

  /// No description provided for @composioAndArcade.
  ///
  /// In en, this message translates to:
  /// **'Composio and Arcade'**
  String get composioAndArcade;

  /// No description provided for @connectorHubsBringHundredsOfApps.
  ///
  /// In en, this message translates to:
  /// **'Connector hubs bring hundreds of apps through one MCP server. The node’s key is sent with every call, and each person’s id, so everyone uses their own connected accounts.'**
  String get connectorHubsBringHundredsOfApps;

  /// No description provided for @noConnectorHubs.
  ///
  /// In en, this message translates to:
  /// **'No connector hubs'**
  String get noConnectorHubs;

  /// No description provided for @presetsFromTheNodeAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Presets from the node appear here when available.'**
  String get presetsFromTheNodeAppearHere;

  /// No description provided for @singleSignOn.
  ///
  /// In en, this message translates to:
  /// **'Single sign-on'**
  String get singleSignOn;

  /// No description provided for @openidConnectProvidersOktaEntraId.
  ///
  /// In en, this message translates to:
  /// **'OpenID Connect providers (Okta, Entra ID, Google Workspace, Keycloak…). People of a provider’s email domains sign in through it; with “Required”, only through it.'**
  String get openidConnectProvidersOktaEntraId;

  /// No description provided for @redirectUriRegisterItWithThe.
  ///
  /// In en, this message translates to:
  /// **'Redirect URI (register it with the provider)'**
  String get redirectUriRegisterItWithThe;

  /// No description provided for @addAnOpenidConnectProviderSo.
  ///
  /// In en, this message translates to:
  /// **'Add an OpenID Connect provider so people can sign in with your directory.'**
  String get addAnOpenidConnectProviderSo;

  /// No description provided for @addAProvider.
  ///
  /// In en, this message translates to:
  /// **'Add a provider'**
  String get addAProvider;

  /// No description provided for @edit2.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String edit2(Object name);

  /// No description provided for @slug.
  ///
  /// In en, this message translates to:
  /// **'Slug'**
  String get slug;

  /// No description provided for @shortIdEGOkta.
  ///
  /// In en, this message translates to:
  /// **'Short id, e.g. okta'**
  String get shortIdEGOkta;

  /// No description provided for @nameShownOnTheSignIn.
  ///
  /// In en, this message translates to:
  /// **'Name shown on the sign-in button'**
  String get nameShownOnTheSignIn;

  /// No description provided for @issuerUrl.
  ///
  /// In en, this message translates to:
  /// **'Issuer URL'**
  String get issuerUrl;

  /// No description provided for @eGHttpsAcmeOktaCom.
  ///
  /// In en, this message translates to:
  /// **'e.g. https://acme.okta.com'**
  String get eGHttpsAcmeOktaCom;

  /// No description provided for @leaveEmptyToKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep it'**
  String get leaveEmptyToKeepIt;

  /// No description provided for @emailDomains.
  ///
  /// In en, this message translates to:
  /// **'Email domains'**
  String get emailDomains;

  /// No description provided for @commaSeparated.
  ///
  /// In en, this message translates to:
  /// **'Comma separated'**
  String get commaSeparated;

  /// No description provided for @groupsClaim.
  ///
  /// In en, this message translates to:
  /// **'Groups claim'**
  String get groupsClaim;

  /// No description provided for @administratorGroups.
  ///
  /// In en, this message translates to:
  /// **'Administrator groups'**
  String get administratorGroups;

  /// No description provided for @membersBecomeAdministrators.
  ///
  /// In en, this message translates to:
  /// **'Members become administrators'**
  String get membersBecomeAdministrators;

  /// No description provided for @requiredForTheseDomains.
  ///
  /// In en, this message translates to:
  /// **'Required for these domains'**
  String get requiredForTheseDomains;

  /// No description provided for @peopleOnTheseDomainsCanOnly.
  ///
  /// In en, this message translates to:
  /// **'People on these domains can only sign in this way.'**
  String get peopleOnTheseDomainsCanOnly;

  /// No description provided for @offerThisProviderOnTheSign.
  ///
  /// In en, this message translates to:
  /// **'Offer this provider on the sign-in screen.'**
  String get offerThisProviderOnTheSign;

  /// No description provided for @scimToken.
  ///
  /// In en, this message translates to:
  /// **'SCIM token'**
  String get scimToken;

  /// No description provided for @bearerTokenShownOnceTheOld.
  ///
  /// In en, this message translates to:
  /// **'Bearer token (shown once; the old one stops working)'**
  String get bearerTokenShownOnceTheOld;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @organizationName.
  ///
  /// In en, this message translates to:
  /// **'Organization name'**
  String get organizationName;

  /// No description provided for @emailDomainsCommaSeparated.
  ///
  /// In en, this message translates to:
  /// **'Email domains (comma separated)'**
  String get emailDomainsCommaSeparated;

  /// No description provided for @directoryScim20.
  ///
  /// In en, this message translates to:
  /// **'Directory (SCIM 2.0)'**
  String get directoryScim20;

  /// No description provided for @yourIdentityProviderCreatesUpdatesAnd.
  ///
  /// In en, this message translates to:
  /// **'Your identity provider creates, updates and offboards people here. Offboarding disables the account, ends its sessions, revokes its connections and stops its computers.'**
  String get yourIdentityProviderCreatesUpdatesAnd;

  /// No description provided for @newToken.
  ///
  /// In en, this message translates to:
  /// **'New token'**
  String get newToken;

  /// No description provided for @needsSetup.
  ///
  /// In en, this message translates to:
  /// **'needs setup'**
  String get needsSetup;

  /// No description provided for @directoryGroupsWhoseMembersAreAdministrators.
  ///
  /// In en, this message translates to:
  /// **'Directory groups whose members are administrators'**
  String get directoryGroupsWhoseMembersAreAdministrators;

  /// No description provided for @organizations.
  ///
  /// In en, this message translates to:
  /// **'Organizations'**
  String get organizations;

  /// No description provided for @peopleArePlacedInTheirOrganization.
  ///
  /// In en, this message translates to:
  /// **'People are placed in their organization by email domain, sharing its project.'**
  String get peopleArePlacedInTheirOrganization;

  /// No description provided for @noOrganizations.
  ///
  /// In en, this message translates to:
  /// **'No organizations'**
  String get noOrganizations;

  /// No description provided for @addOneSoPeopleLandIn.
  ///
  /// In en, this message translates to:
  /// **'Add one so people land in a shared project by email domain.'**
  String get addOneSoPeopleLandIn;

  /// No description provided for @workloadIdentitySpiffe.
  ///
  /// In en, this message translates to:
  /// **'Workload identity (SPIFFE)'**
  String get workloadIdentitySpiffe;

  /// No description provided for @theAgentRuntimeProvesWhoIt.
  ///
  /// In en, this message translates to:
  /// **'The agent runtime proves who it is with a JWT-SVID before the node runs its calls.'**
  String get theAgentRuntimeProvesWhoIt;

  /// No description provided for @trustDomain.
  ///
  /// In en, this message translates to:
  /// **'Trust domain'**
  String get trustDomain;

  /// No description provided for @eGBuddyInternal.
  ///
  /// In en, this message translates to:
  /// **'e.g. buddy.internal'**
  String get eGBuddyInternal;

  /// No description provided for @jwksBundleUrl.
  ///
  /// In en, this message translates to:
  /// **'JWKS bundle URL'**
  String get jwksBundleUrl;

  /// No description provided for @eGHttpSpireOidc8008.
  ///
  /// In en, this message translates to:
  /// **'e.g. http://spire-oidc:8008/keys'**
  String get eGHttpSpireOidc8008;

  /// No description provided for @audience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get audience;

  /// No description provided for @requireIt.
  ///
  /// In en, this message translates to:
  /// **'Require it'**
  String get requireIt;

  /// No description provided for @callsWithoutAValidSvidAre.
  ///
  /// In en, this message translates to:
  /// **'Calls without a valid SVID are refused.'**
  String get callsWithoutAValidSvidAre;

  /// No description provided for @optionalForNow.
  ///
  /// In en, this message translates to:
  /// **'Optional for now.'**
  String get optionalForNow;

  /// No description provided for @saveDirectorySettings.
  ///
  /// In en, this message translates to:
  /// **'Save directory settings'**
  String get saveDirectorySettings;

  /// No description provided for @peopleFromTheDirectory.
  ///
  /// In en, this message translates to:
  /// **'People from the directory'**
  String get peopleFromTheDirectory;

  /// No description provided for @provisionedAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count} provisioned accounts'**
  String provisionedAccounts(Object count);

  /// No description provided for @noDirectoryPeopleYet.
  ///
  /// In en, this message translates to:
  /// **'No directory people yet'**
  String get noDirectoryPeopleYet;

  /// No description provided for @accountsAppearHereOnceYourIdentity.
  ///
  /// In en, this message translates to:
  /// **'Accounts appear here once your identity provider syncs them.'**
  String get accountsAppearHereOnceYourIdentity;

  /// No description provided for @offboard.
  ///
  /// In en, this message translates to:
  /// **'Offboard {user_name}?'**
  String offboard(Object user_name);

  /// No description provided for @disablesTheAccountNowEndsIts.
  ///
  /// In en, this message translates to:
  /// **'Disables the account now, ends its sessions, revokes its connections and stops its computers.'**
  String get disablesTheAccountNowEndsIts;

  /// No description provided for @offboard2.
  ///
  /// In en, this message translates to:
  /// **'Offboard'**
  String get offboard2;

  /// No description provided for @modelsByPurpose.
  ///
  /// In en, this message translates to:
  /// **'Models by purpose'**
  String get modelsByPurpose;

  /// No description provided for @outputPricePer1mTokens.
  ///
  /// In en, this message translates to:
  /// **'Output price per 1M tokens'**
  String get outputPricePer1mTokens;

  /// No description provided for @noPricedModelsYet.
  ///
  /// In en, this message translates to:
  /// **'No priced models yet.'**
  String get noPricedModelsYet;

  /// No description provided for @searchProviderOrModel.
  ///
  /// In en, this message translates to:
  /// **'Search provider or model'**
  String get searchProviderOrModel;

  /// No description provided for @importFromVercel.
  ///
  /// In en, this message translates to:
  /// **'Import from Vercel'**
  String get importFromVercel;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @needsAPrice.
  ///
  /// In en, this message translates to:
  /// **'Needs a price'**
  String get needsAPrice;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @addAProviderFirstThenAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a provider first, then add its models here.'**
  String get addAProviderFirstThenAdd;

  /// No description provided for @noModelsMatch.
  ///
  /// In en, this message translates to:
  /// **'No models match.'**
  String get noModelsMatch;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @purpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get purpose;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @enableModel.
  ///
  /// In en, this message translates to:
  /// **'Enable model'**
  String get enableModel;

  /// No description provided for @disableModel.
  ///
  /// In en, this message translates to:
  /// **'Disable model'**
  String get disableModel;

  /// No description provided for @editModel.
  ///
  /// In en, this message translates to:
  /// **'Edit model'**
  String get editModel;

  /// No description provided for @vercelModelsImported.
  ///
  /// In en, this message translates to:
  /// **'Vercel models imported'**
  String get vercelModelsImported;

  /// No description provided for @addedUpdatedUnchangedAtVercelS.
  ///
  /// In en, this message translates to:
  /// **'{integer} added · {integer2} updated · {integer3} unchanged, at Vercel\'\'s price +{compactDecimal}%.'**
  String addedUpdatedUnchangedAtVercelS(
    Object integer,
    Object integer2,
    Object integer3,
    Object compactDecimal,
  );

  /// No description provided for @needAPriceBeforeTheyAre.
  ///
  /// In en, this message translates to:
  /// **'{count} need a price before they are served: {value}{value2}'**
  String needAPriceBeforeTheyAre(Object count, Object value, Object value2);

  /// No description provided for @importedBeforeAreNoLongerListed.
  ///
  /// In en, this message translates to:
  /// **'{count} imported before are no longer listed by Vercel (kept, remove them if unused): {value}{value2}'**
  String importedBeforeAreNoLongerListed(
    Object count,
    Object value,
    Object value2,
  );

  /// No description provided for @remove2.
  ///
  /// In en, this message translates to:
  /// **'Remove {id}?'**
  String remove2(Object id);

  /// No description provided for @agentsUsingItWillFallBack.
  ///
  /// In en, this message translates to:
  /// **'Agents using it will fall back to the default model from {name}.'**
  String agentsUsingItWillFallBack(Object name);

  /// No description provided for @fastDecisionModel.
  ///
  /// In en, this message translates to:
  /// **'Fast decision model'**
  String get fastDecisionModel;

  /// No description provided for @appSelectionRoutingProgressAndCompletion.
  ///
  /// In en, this message translates to:
  /// **'App selection, routing, progress and completion checks.'**
  String get appSelectionRoutingProgressAndCompletion;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @decisionsUseTheFastModelBelow.
  ///
  /// In en, this message translates to:
  /// **'Decisions use the fast model below together with each agent’s own model.'**
  String get decisionsUseTheFastModelBelow;

  /// No description provided for @pickAProviderAndModelBelow.
  ///
  /// In en, this message translates to:
  /// **'Pick a provider and model below to turn it on. Until then every agent decides with its own model.'**
  String get pickAProviderAndModelBelow;

  /// No description provided for @everyAgentDecidesWithItsOwn.
  ///
  /// In en, this message translates to:
  /// **'Every agent decides with its own model.'**
  String get everyAgentDecidesWithItsOwn;

  /// No description provided for @autoApproveLowRiskCalls.
  ///
  /// In en, this message translates to:
  /// **'Auto-approve low-risk calls'**
  String get autoApproveLowRiskCalls;

  /// No description provided for @everyOtherActionStillWaitsFor.
  ///
  /// In en, this message translates to:
  /// **'Every other action still waits for a person; approvals are written to the work log.'**
  String get everyOtherActionStillWaitsFor;

  /// No description provided for @agentsMakeImagesThroughThePlatform.
  ///
  /// In en, this message translates to:
  /// **'Agents make images through the platform\'\'s image function, never with their own chat model, so any agent can make images. Mark a model \"Image\" on the Models page to offer it here.'**
  String get agentsMakeImagesThroughThePlatform;

  /// No description provided for @imagesAreMadeWithTheModel.
  ///
  /// In en, this message translates to:
  /// **'Images are made with the model below and charged at its prices on the Models page.'**
  String get imagesAreMadeWithTheModel;

  /// No description provided for @pickAProviderAndModelBelow2.
  ///
  /// In en, this message translates to:
  /// **'Pick a provider and model below to turn it on. Until then agents cannot make images.'**
  String get pickAProviderAndModelBelow2;

  /// No description provided for @agentsCannotMakeImages.
  ///
  /// In en, this message translates to:
  /// **'Agents cannot make images.'**
  String get agentsCannotMakeImages;

  /// No description provided for @liveVoice.
  ///
  /// In en, this message translates to:
  /// **'Live voice'**
  String get liveVoice;

  /// No description provided for @powersTalkOnTheHomeDecillion.
  ///
  /// In en, this message translates to:
  /// **'Powers Talk on the home Decillion assistant sheet: mic → transcription → Decillion assistant → speech. Run deploy/voice (Parakeet V3 + Kokoro) as an OpenAI-compatible provider, mark its models Speech / Transcription, then enable the roles below.'**
  String get powersTalkOnTheHomeDecillion;

  /// No description provided for @noEnabledLlmProviderWithAn.
  ///
  /// In en, this message translates to:
  /// **'No enabled LLM provider with an API key yet. Add one under AI › Providers first.'**
  String get noEnabledLlmProviderWithAn;

  /// No description provided for @eachRoleNeedsAModelMarked.
  ///
  /// In en, this message translates to:
  /// **'Each role needs a model marked for that purpose on AI › Models.'**
  String get eachRoleNeedsAModelMarked;

  /// No description provided for @transcriptionStt.
  ///
  /// In en, this message translates to:
  /// **'Transcription (STT)'**
  String get transcriptionStt;

  /// No description provided for @turnsThePersonSSpokenAudio.
  ///
  /// In en, this message translates to:
  /// **'Turns the person\'\'s spoken audio into text before the Decillion assistant answers. Mark a model \"Transcription\" on the Models page (e.g. parakeet-tdt-0.6b-v3).'**
  String get turnsThePersonSSpokenAudio;

  /// No description provided for @speechTts.
  ///
  /// In en, this message translates to:
  /// **'Speech (TTS)'**
  String get speechTts;

  /// No description provided for @speaksBuddySReplyAloudMark.
  ///
  /// In en, this message translates to:
  /// **'Speaks Buddy\'\'s reply aloud. Mark a model \"Speech\" on the Models page (e.g. kokoro). Optional voice name is passed to the provider.'**
  String get speaksBuddySReplyAloudMark;

  /// No description provided for @liveRealtime.
  ///
  /// In en, this message translates to:
  /// **'Live (realtime)'**
  String get liveRealtime;

  /// No description provided for @optionalEndToEndRealtimeModel.
  ///
  /// In en, this message translates to:
  /// **'Optional end-to-end realtime model. Leave off when using separate transcription + speech (recommended for the local sidecar).'**
  String get optionalEndToEndRealtimeModel;

  /// No description provided for @pickAProviderAndModelBelow3.
  ///
  /// In en, this message translates to:
  /// **'Pick a provider and model below to turn it on.'**
  String get pickAProviderAndModelBelow3;

  /// No description provided for @roleIsOffTalkWillNot.
  ///
  /// In en, this message translates to:
  /// **'Role is off; Talk will not use it.'**
  String get roleIsOffTalkWillNot;

  /// No description provided for @voiceNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Voice name (optional)'**
  String get voiceNameOptional;

  /// No description provided for @afHeartAlloyPuck.
  ///
  /// In en, this message translates to:
  /// **'af_heart, alloy, Puck…'**
  String get afHeartAlloyPuck;

  /// No description provided for @pressEnterToSaveLeaveBlank.
  ///
  /// In en, this message translates to:
  /// **'Press Enter to save. Leave blank for the model default.'**
  String get pressEnterToSaveLeaveBlank;

  /// No description provided for @noneNotUsed.
  ///
  /// In en, this message translates to:
  /// **'None — not used'**
  String get noneNotUsed;

  /// No description provided for @thisProviderOffersNoModelFor.
  ///
  /// In en, this message translates to:
  /// **'This provider offers no model for this purpose yet. Mark one for it on the Models page.'**
  String get thisProviderOffersNoModelFor;

  /// No description provided for @memoryChatModel.
  ///
  /// In en, this message translates to:
  /// **'Memory chat model'**
  String get memoryChatModel;

  /// No description provided for @readsEachFinishedConversationAndWrites.
  ///
  /// In en, this message translates to:
  /// **'Reads each finished conversation and writes down preferences, decisions, people, and ways of working.'**
  String get readsEachFinishedConversationAndWrites;

  /// No description provided for @embeddingModel.
  ///
  /// In en, this message translates to:
  /// **'Embedding model'**
  String get embeddingModel;

  /// No description provided for @turnsMemoriesIntoVectorsSoAgents.
  ///
  /// In en, this message translates to:
  /// **'Turns memories into vectors so agents find relevant context by meaning. Changing it re-indexes every project.'**
  String get turnsMemoriesIntoVectorsSoAgents;

  /// No description provided for @projectsPayForMemoryTokenUse.
  ///
  /// In en, this message translates to:
  /// **'Projects pay for memory token use at the model prices configured on Models, counted against the project budget.'**
  String get projectsPayForMemoryTokenUse;

  /// No description provided for @reIndexEveryProject.
  ///
  /// In en, this message translates to:
  /// **'Re-index every project?'**
  String get reIndexEveryProject;

  /// No description provided for @changingTheEmbeddingModelRebuildsEvery.
  ///
  /// In en, this message translates to:
  /// **'Changing the embedding model rebuilds every project’s memory index. Recall is slower until it finishes.'**
  String get changingTheEmbeddingModelRebuildsEvery;

  /// No description provided for @changeModel.
  ///
  /// In en, this message translates to:
  /// **'Change model'**
  String get changeModel;

  /// No description provided for @inEffect.
  ///
  /// In en, this message translates to:
  /// **'In effect'**
  String get inEffect;

  /// No description provided for @partlyInEffect.
  ///
  /// In en, this message translates to:
  /// **'Partly in effect'**
  String get partlyInEffect;

  /// No description provided for @notInEffect.
  ///
  /// In en, this message translates to:
  /// **'Not in effect'**
  String get notInEffect;

  /// No description provided for @agentsOnThisNode.
  ///
  /// In en, this message translates to:
  /// **'{count} agents on this node'**
  String agentsOnThisNode(Object count);

  /// No description provided for @importCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Import catalogue'**
  String get importCatalogue;

  /// No description provided for @addAgent.
  ///
  /// In en, this message translates to:
  /// **'Add agent'**
  String get addAgent;

  /// No description provided for @marketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get marketplace;

  /// No description provided for @listed.
  ///
  /// In en, this message translates to:
  /// **'Listed'**
  String get listed;

  /// No description provided for @inReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get inReview;

  /// No description provided for @denied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get denied;

  /// No description provided for @unlisted.
  ///
  /// In en, this message translates to:
  /// **'Unlisted'**
  String get unlisted;

  /// No description provided for @backboneModels.
  ///
  /// In en, this message translates to:
  /// **'Backbone models'**
  String get backboneModels;

  /// No description provided for @noAgentsYet.
  ///
  /// In en, this message translates to:
  /// **'No agents yet.'**
  String get noAgentsYet;

  /// No description provided for @searchAgentNameHandleOwnerModel.
  ///
  /// In en, this message translates to:
  /// **'Search agent name, @handle, owner, model, or fallbacks…'**
  String get searchAgentNameHandleOwnerModel;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @noAgentsHaveBeenCreatedOn.
  ///
  /// In en, this message translates to:
  /// **'No agents have been created on this node yet.'**
  String get noAgentsHaveBeenCreatedOn;

  /// No description provided for @noAgentsMatchThisSearchOr.
  ///
  /// In en, this message translates to:
  /// **'No agents match this search or filter.'**
  String get noAgentsMatchThisSearchOr;

  /// No description provided for @agent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get agent;

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @backbone.
  ///
  /// In en, this message translates to:
  /// **'Backbone'**
  String get backbone;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// No description provided for @listInMarket.
  ///
  /// In en, this message translates to:
  /// **'List in market'**
  String get listInMarket;

  /// No description provided for @unlist.
  ///
  /// In en, this message translates to:
  /// **'Unlist'**
  String get unlist;

  /// No description provided for @apps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get apps;

  /// No description provided for @fromMcpServers.
  ///
  /// In en, this message translates to:
  /// **'From MCP servers'**
  String get fromMcpServers;

  /// No description provided for @mcpDirectoryOff.
  ///
  /// In en, this message translates to:
  /// **'MCP directory (off)'**
  String get mcpDirectoryOff;

  /// No description provided for @fromTheMcpDirectory.
  ///
  /// In en, this message translates to:
  /// **'From the MCP directory'**
  String get fromTheMcpDirectory;

  /// No description provided for @inTheCatalog.
  ///
  /// In en, this message translates to:
  /// **'In the catalog'**
  String get inTheCatalog;

  /// No description provided for @searchApps.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get searchApps;

  /// No description provided for @apps2.
  ///
  /// In en, this message translates to:
  /// **'Apps ({count})'**
  String apps2(Object count);

  /// No description provided for @noApps.
  ///
  /// In en, this message translates to:
  /// **'No apps'**
  String get noApps;

  /// No description provided for @peopleAddAppsFromTheMcp.
  ///
  /// In en, this message translates to:
  /// **'People add apps from the MCP directory in a room’s Apps; add one for everyone by its address.'**
  String get peopleAddAppsFromTheMcp;

  /// No description provided for @noAppsMatchYourSearch.
  ///
  /// In en, this message translates to:
  /// **'No apps match your search.'**
  String get noAppsMatchYourSearch;

  /// No description provided for @mcpServer.
  ///
  /// In en, this message translates to:
  /// **'MCP server'**
  String get mcpServer;

  /// No description provided for @signInClient.
  ///
  /// In en, this message translates to:
  /// **'Sign-in client'**
  String get signInClient;

  /// No description provided for @list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// No description provided for @authorizationEndpointOptional.
  ///
  /// In en, this message translates to:
  /// **'Authorization endpoint (optional)'**
  String get authorizationEndpointOptional;

  /// No description provided for @tokenEndpointOptional.
  ///
  /// In en, this message translates to:
  /// **'Token endpoint (optional)'**
  String get tokenEndpointOptional;

  /// No description provided for @scopesOptional.
  ///
  /// In en, this message translates to:
  /// **'Scopes (optional)'**
  String get scopesOptional;

  /// No description provided for @extraSignInParametersOptionalName.
  ///
  /// In en, this message translates to:
  /// **'Extra sign-in parameters (optional, name=value&…)'**
  String get extraSignInParametersOptionalName;

  /// No description provided for @signInClientFor.
  ///
  /// In en, this message translates to:
  /// **'Sign-in client for {name}'**
  String signInClientFor(Object name);

  /// No description provided for @forAProviderThatWillNot.
  ///
  /// In en, this message translates to:
  /// **'For a provider that will not register Buddy by itself: create an OAuth client there, then save it here. People sign in with it; its secret stays on the node.'**
  String get forAProviderThatWillNot;

  /// No description provided for @redirectAddress.
  ///
  /// In en, this message translates to:
  /// **'Redirect address'**
  String get redirectAddress;

  /// No description provided for @savedTypeANewOneTo.
  ///
  /// In en, this message translates to:
  /// **'Saved. Type a new one to replace it'**
  String get savedTypeANewOneTo;

  /// No description provided for @removeClient.
  ///
  /// In en, this message translates to:
  /// **'Remove client'**
  String get removeClient;

  /// No description provided for @reviewStatus.
  ///
  /// In en, this message translates to:
  /// **'Review status'**
  String get reviewStatus;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @mostOfferedSkills.
  ///
  /// In en, this message translates to:
  /// **'Most offered skills'**
  String get mostOfferedSkills;

  /// No description provided for @nobodyListsSkillsYet.
  ///
  /// In en, this message translates to:
  /// **'Nobody lists skills yet.'**
  String get nobodyListsSkillsYet;

  /// No description provided for @searchNameUsernameOrSkills.
  ///
  /// In en, this message translates to:
  /// **'Search name, username, or skills'**
  String get searchNameUsernameOrSkills;

  /// No description provided for @noHireableTalentMatchesThisStatus.
  ///
  /// In en, this message translates to:
  /// **'No hireable talent matches this status.'**
  String get noHireableTalentMatchesThisStatus;

  /// No description provided for @noPeopleMatchYourSearch.
  ///
  /// In en, this message translates to:
  /// **'No people match your search.'**
  String get noPeopleMatchYourSearch;

  /// No description provided for @person.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get person;

  /// No description provided for @skills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get skills;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @deny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get deny;

  /// No description provided for @hour.
  ///
  /// In en, this message translates to:
  /// **'\${amount} / hour'**
  String hour(Object amount);

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'\${amount} / month'**
  String month(Object amount);

  /// No description provided for @fixed.
  ///
  /// In en, this message translates to:
  /// **'\${amount} fixed'**
  String fixed(Object amount);

  /// No description provided for @openRequests.
  ///
  /// In en, this message translates to:
  /// **'Open requests'**
  String get openRequests;

  /// No description provided for @whatPartnersReadNow.
  ///
  /// In en, this message translates to:
  /// **'What partners read now'**
  String get whatPartnersReadNow;

  /// No description provided for @takenDown.
  ///
  /// In en, this message translates to:
  /// **'Taken down'**
  String get takenDown;

  /// No description provided for @removedByAnAdmin.
  ///
  /// In en, this message translates to:
  /// **'Removed by an admin'**
  String get removedByAnAdmin;

  /// No description provided for @partnerKeys.
  ///
  /// In en, this message translates to:
  /// **'Partner keys'**
  String get partnerKeys;

  /// No description provided for @searchTitleCategoryCompanyOrPoster.
  ///
  /// In en, this message translates to:
  /// **'Search title, category, company or poster'**
  String get searchTitleCategoryCompanyOrPoster;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests'**
  String get noRequests;

  /// No description provided for @jobsPeoplePostForTalentShow.
  ///
  /// In en, this message translates to:
  /// **'Jobs people post for talent show up here.'**
  String get jobsPeoplePostForTalentShow;

  /// No description provided for @company.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get company;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @takeDown.
  ///
  /// In en, this message translates to:
  /// **'Take down'**
  String get takeDown;

  /// No description provided for @partnersReadTheOpenRequestsOn.
  ///
  /// In en, this message translates to:
  /// **'Partners read the open requests on the developer host: GET /v1/partner/talent-requests with Authorization: Bearer pk_live_….'**
  String get partnersReadTheOpenRequestsOn;

  /// No description provided for @newPartnerKey.
  ///
  /// In en, this message translates to:
  /// **'New partner key'**
  String get newPartnerKey;

  /// No description provided for @noPartnerKeysYet.
  ///
  /// In en, this message translates to:
  /// **'No partner keys yet.'**
  String get noPartnerKeysYet;

  /// No description provided for @revoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get revoke;

  /// No description provided for @partnerName.
  ///
  /// In en, this message translates to:
  /// **'Partner name'**
  String get partnerName;

  /// No description provided for @acmeRecruiting.
  ///
  /// In en, this message translates to:
  /// **'Acme Recruiting'**
  String get acmeRecruiting;

  /// No description provided for @copyTheKeyNow.
  ///
  /// In en, this message translates to:
  /// **'Copy the key now'**
  String get copyTheKeyNow;

  /// No description provided for @itIsShownOnlyThisOnce.
  ///
  /// In en, this message translates to:
  /// **'It is shown only this once. Give it to the partner; only its last four characters are kept.'**
  String get itIsShownOnlyThisOnce;

  /// No description provided for @revoke2.
  ///
  /// In en, this message translates to:
  /// **'Revoke {name}?'**
  String revoke2(Object name);

  /// No description provided for @thePartnerCanNoLongerRead.
  ///
  /// In en, this message translates to:
  /// **'The partner can no longer read requests with it. This cannot be undone.'**
  String get thePartnerCanNoLongerRead;

  /// No description provided for @workingWithToReview.
  ///
  /// In en, this message translates to:
  /// **'Working, with {warn} to review'**
  String workingWithToReview(Object warn);

  /// No description provided for @healthyDeployment.
  ///
  /// In en, this message translates to:
  /// **'Healthy deployment'**
  String get healthyDeployment;

  /// No description provided for @reCheckTheDeploymentToLoad.
  ///
  /// In en, this message translates to:
  /// **'Re-check the deployment to load live configuration checks.'**
  String get reCheckTheDeploymentToLoad;

  /// No description provided for @checkedSecretsAreNeverShownOnly.
  ///
  /// In en, this message translates to:
  /// **'Checked {date}. Secrets are never shown, only whether they are set.'**
  String checkedSecretsAreNeverShownOnly(Object date);

  /// No description provided for @healthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get healthy;

  /// No description provided for @worthALook.
  ///
  /// In en, this message translates to:
  /// **'Worth a look'**
  String get worthALook;

  /// No description provided for @needFixing.
  ///
  /// In en, this message translates to:
  /// **'Need fixing'**
  String get needFixing;

  /// No description provided for @brokenOrUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Broken or unsafe'**
  String get brokenOrUnsafe;

  /// No description provided for @nothingBroken.
  ///
  /// In en, this message translates to:
  /// **'Nothing broken'**
  String get nothingBroken;

  /// No description provided for @worksButSomethingIsUnset.
  ///
  /// In en, this message translates to:
  /// **'Works, but something is unset'**
  String get worksButSomethingIsUnset;

  /// No description provided for @noHealthReport.
  ///
  /// In en, this message translates to:
  /// **'No health report'**
  String get noHealthReport;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live · {period}'**
  String live(Object period);

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @resources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get resources;

  /// No description provided for @cpuLoad.
  ///
  /// In en, this message translates to:
  /// **'CPU load'**
  String get cpuLoad;

  /// No description provided for @memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @disk.
  ///
  /// In en, this message translates to:
  /// **'Disk'**
  String get disk;

  /// No description provided for @modules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get modules;

  /// No description provided for @uptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get uptime;

  /// No description provided for @runtime.
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get runtime;

  /// No description provided for @process.
  ///
  /// In en, this message translates to:
  /// **'Process {bytes}'**
  String process(Object bytes);

  /// No description provided for @ofProcess.
  ///
  /// In en, this message translates to:
  /// **'{bytes} of {bytes2} · process {bytes3}'**
  String ofProcess(Object bytes, Object bytes2, Object bytes3);

  /// No description provided for @moduleHealth.
  ///
  /// In en, this message translates to:
  /// **'Module health'**
  String get moduleHealth;

  /// No description provided for @noTelemetryYet.
  ///
  /// In en, this message translates to:
  /// **'No telemetry yet.'**
  String get noTelemetryYet;

  /// No description provided for @mesh.
  ///
  /// In en, this message translates to:
  /// **'Mesh'**
  String get mesh;

  /// No description provided for @thisNodeIsNotFederatedWith.
  ///
  /// In en, this message translates to:
  /// **'This node is not federated with any other.'**
  String get thisNodeIsNotFederatedWith;

  /// No description provided for @lastSeen.
  ///
  /// In en, this message translates to:
  /// **'{value} · last seen {date}'**
  String lastSeen(Object value, Object date);

  /// No description provided for @adapters.
  ///
  /// In en, this message translates to:
  /// **'Adapters · {value}'**
  String adapters(Object value);

  /// No description provided for @actionNamespaces.
  ///
  /// In en, this message translates to:
  /// **'Action namespaces'**
  String get actionNamespaces;

  /// No description provided for @loaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded'**
  String get loaded;

  /// No description provided for @activeAdapters.
  ///
  /// In en, this message translates to:
  /// **'Active adapters'**
  String get activeAdapters;

  /// No description provided for @errors.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get errors;

  /// No description provided for @searchNamespacesAndAdapters.
  ///
  /// In en, this message translates to:
  /// **'Search namespaces and adapters'**
  String get searchNamespacesAndAdapters;

  /// No description provided for @namespaces.
  ///
  /// In en, this message translates to:
  /// **'Namespaces'**
  String get namespaces;

  /// No description provided for @adapters2.
  ///
  /// In en, this message translates to:
  /// **'Adapters'**
  String get adapters2;

  /// No description provided for @withErrors.
  ///
  /// In en, this message translates to:
  /// **'With errors'**
  String get withErrors;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @makeActive.
  ///
  /// In en, this message translates to:
  /// **'Make active'**
  String get makeActive;

  /// No description provided for @unload.
  ///
  /// In en, this message translates to:
  /// **'Unload {name}?'**
  String unload(Object name);

  /// No description provided for @itsActionsStopAnsweringUntilIt.
  ///
  /// In en, this message translates to:
  /// **'Its actions stop answering until it is loaded again.'**
  String get itsActionsStopAnsweringUntilIt;

  /// No description provided for @unload2.
  ///
  /// In en, this message translates to:
  /// **'Unload'**
  String get unload2;

  /// No description provided for @noModulesMatch.
  ///
  /// In en, this message translates to:
  /// **'No modules match'**
  String get noModulesMatch;

  /// No description provided for @tryADifferentNamespaceOrAdapter.
  ///
  /// In en, this message translates to:
  /// **'Try a different namespace or adapter name.'**
  String get tryADifferentNamespaceOrAdapter;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @warnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get warnings;

  /// No description provided for @copyFilteredLog.
  ///
  /// In en, this message translates to:
  /// **'Copy filtered log'**
  String get copyFilteredLog;

  /// No description provided for @filteredLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Filtered log copied'**
  String get filteredLogCopied;

  /// No description provided for @eventsPerMinute.
  ///
  /// In en, this message translates to:
  /// **'Events per minute'**
  String get eventsPerMinute;

  /// No description provided for @filterByText.
  ///
  /// In en, this message translates to:
  /// **'Filter by text…'**
  String get filterByText;

  /// No description provided for @noLinesYetForThisFilter.
  ///
  /// In en, this message translates to:
  /// **'No lines yet for this filter. Reproduce the problem, then refresh.'**
  String get noLinesYetForThisFilter;

  /// No description provided for @started2.
  ///
  /// In en, this message translates to:
  /// **'{id} · started {date}'**
  String started2(Object id, Object date);

  /// No description provided for @openProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get openProject;

  /// No description provided for @terminate.
  ///
  /// In en, this message translates to:
  /// **'Terminate'**
  String get terminate;

  /// No description provided for @runningNow.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get runningNow;

  /// No description provided for @noneRunning.
  ///
  /// In en, this message translates to:
  /// **'None running'**
  String get noneRunning;

  /// No description provided for @projectsComputers.
  ///
  /// In en, this message translates to:
  /// **'Projects\'\' computers'**
  String get projectsComputers;

  /// No description provided for @notUsedByAProject.
  ///
  /// In en, this message translates to:
  /// **'Not used by a project'**
  String get notUsedByAProject;

  /// No description provided for @everyRunningMachineBelongsToA.
  ///
  /// In en, this message translates to:
  /// **'Every running machine belongs to a project.'**
  String get everyRunningMachineBelongsToA;

  /// No description provided for @runningWithoutAProjectCheckThese.
  ///
  /// In en, this message translates to:
  /// **'Running without a project: check these'**
  String get runningWithoutAProjectCheckThese;

  /// No description provided for @theseRunAtTheProviderBut.
  ///
  /// In en, this message translates to:
  /// **'These run at the provider but no project on this node uses them.'**
  String get theseRunAtTheProviderBut;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @noProjectComputerIsRunningRight.
  ///
  /// In en, this message translates to:
  /// **'No project computer is running right now.'**
  String get noProjectComputerIsRunningRight;

  /// No description provided for @terminateThisMachine.
  ///
  /// In en, this message translates to:
  /// **'Terminate this machine?'**
  String get terminateThisMachine;

  /// No description provided for @runsAtTheProviderWithoutA.
  ///
  /// In en, this message translates to:
  /// **'{id} runs at the provider without a project on this node. Terminating it stops its billing and deletes it; this cannot be undone.'**
  String runsAtTheProviderWithoutA(Object id);

  /// No description provided for @volumes.
  ///
  /// In en, this message translates to:
  /// **'Volumes'**
  String get volumes;

  /// No description provided for @holdingAProjectSFiles.
  ///
  /// In en, this message translates to:
  /// **'Holding a project\'\'s files'**
  String get holdingAProjectSFiles;

  /// No description provided for @withNoProject.
  ///
  /// In en, this message translates to:
  /// **'With no project'**
  String get withNoProject;

  /// No description provided for @leftFromDeletedProjectsOrNot.
  ///
  /// In en, this message translates to:
  /// **'Left from deleted projects, or not this node\'\'s'**
  String get leftFromDeletedProjectsOrNot;

  /// No description provided for @searchByProjectVolumeNameOr.
  ///
  /// In en, this message translates to:
  /// **'Search by project, volume name or id'**
  String get searchByProjectVolumeNameOr;

  /// No description provided for @projects.
  ///
  /// In en, this message translates to:
  /// **'Projects ({count})'**
  String projects(Object count);

  /// No description provided for @noVolumeHoldsAProjectS.
  ///
  /// In en, this message translates to:
  /// **'No volume holds a project\'\'s files.'**
  String get noVolumeHoldsAProjectS;

  /// No description provided for @noProject.
  ///
  /// In en, this message translates to:
  /// **'No project ({count})'**
  String noProject(Object count);

  /// No description provided for @nothingOnThisNodeUsesThese.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this node uses these. Remove them at the provider only after checking they are not needed.'**
  String get nothingOnThisNodeUsesThese;

  /// No description provided for @shownInTheMarket.
  ///
  /// In en, this message translates to:
  /// **'Shown in the market'**
  String get shownInTheMarket;

  /// No description provided for @tapACategoryBelowToTurn.
  ///
  /// In en, this message translates to:
  /// **'Tap a category below to turn it on or off.'**
  String get tapACategoryBelowToTurn;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @addedForThisNode.
  ///
  /// In en, this message translates to:
  /// **'Added for this node'**
  String get addedForThisNode;

  /// No description provided for @filterCategories.
  ///
  /// In en, this message translates to:
  /// **'Filter categories'**
  String get filterCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @selectedCategoriesAreOfferedWhenListing.
  ///
  /// In en, this message translates to:
  /// **'Selected categories are offered when listing an agent.'**
  String get selectedCategoriesAreOfferedWhenListing;

  /// No description provided for @noCustomCategoriesYetAddOne.
  ///
  /// In en, this message translates to:
  /// **'No custom categories yet. Add one for a niche your node serves.'**
  String get noCustomCategoriesYetAddOne;

  /// No description provided for @noCustomCategoryMatches.
  ///
  /// In en, this message translates to:
  /// **'No custom category matches.'**
  String get noCustomCategoryMatches;

  /// No description provided for @eGRealEstate.
  ///
  /// In en, this message translates to:
  /// **'e.g. Real estate'**
  String get eGRealEstate;

  /// No description provided for @enterTheProviderModelIdAnd.
  ///
  /// In en, this message translates to:
  /// **'Enter the provider model id and valid dollar prices (up to six decimals).'**
  String get enterTheProviderModelIdAnd;

  /// No description provided for @aDollarAmountEG0.
  ///
  /// In en, this message translates to:
  /// **'{quoted}: a dollar amount, e.g. 0.04.'**
  String aDollarAmountEG0(Object quoted);

  /// No description provided for @isAlreadyListed.
  ///
  /// In en, this message translates to:
  /// **'{modelId} is already listed.'**
  String isAlreadyListed(Object modelId);

  /// No description provided for @couldNotSaveModel.
  ///
  /// In en, this message translates to:
  /// **'Could not save model: {error}'**
  String couldNotSaveModel(Object error);

  /// No description provided for @agentsCanUseThisAsTheir.
  ///
  /// In en, this message translates to:
  /// **'Agents can use this as their main reasoning model.'**
  String get agentsCanUseThisAsTheir;

  /// No description provided for @usedForAppSelectionRoutingProgress.
  ///
  /// In en, this message translates to:
  /// **'Used for app selection, routing, progress, and completion checks. Agents cannot use it as their main model.'**
  String get usedForAppSelectionRoutingProgress;

  /// No description provided for @turnsMemoriesIntoVectorsForSemantic.
  ///
  /// In en, this message translates to:
  /// **'Turns memories into vectors for semantic recall. Agents cannot use it as their main model.'**
  String get turnsMemoriesIntoVectorsForSemantic;

  /// No description provided for @makesImagesTheNodeSImage.
  ///
  /// In en, this message translates to:
  /// **'Makes images: the node\'\'s image model and the developer API. Priced per image, by its tokens, or both.'**
  String get makesImagesTheNodeSImage;

  /// No description provided for @makesVideosForTheDeveloperApi.
  ///
  /// In en, this message translates to:
  /// **'Makes videos for the developer API, priced per second.'**
  String get makesVideosForTheDeveloperApi;

  /// No description provided for @turnsTextIntoSpeechForTalk.
  ///
  /// In en, this message translates to:
  /// **'Turns text into speech for Talk (Admin → AI → Voice) and the developer API, priced per character.'**
  String get turnsTextIntoSpeechForTalk;

  /// No description provided for @turnsAudioIntoTextForTalk.
  ///
  /// In en, this message translates to:
  /// **'Turns audio into text for Talk (Admin → AI → Voice) and the developer API, priced per minute.'**
  String get turnsAudioIntoTextForTalk;

  /// No description provided for @optionalRealtimeSpeechToSpeechModel.
  ///
  /// In en, this message translates to:
  /// **'Optional realtime speech-to-speech model for Talk. Prefer separate Speech + Transcription for the local sidecar.'**
  String get optionalRealtimeSpeechToSpeechModel;

  /// No description provided for @reranksSearchResultsForTheDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Reranks search results for the developer API, priced per search.'**
  String get reranksSearchResultsForTheDeveloper;

  /// No description provided for @importedFromAtItsPriceTyping.
  ///
  /// In en, this message translates to:
  /// **'Imported from {source} at its price +{compactDecimal}%. Typing a price here sets it by hand.'**
  String importedFromAtItsPriceTyping(Object source, Object compactDecimal);

  /// No description provided for @importedFrom.
  ///
  /// In en, this message translates to:
  /// **'Imported from {source}.'**
  String importedFrom(Object source);

  /// No description provided for @exactlyAsTheProviderNamesIt.
  ///
  /// In en, this message translates to:
  /// **'Exactly as the provider names it.'**
  String get exactlyAsTheProviderNamesIt;

  /// No description provided for @displayNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Display name (optional)'**
  String get displayNameOptional;

  /// No description provided for @whatThisModelIsFor.
  ///
  /// In en, this message translates to:
  /// **'What this model is for'**
  String get whatThisModelIsFor;

  /// No description provided for @agentModel.
  ///
  /// In en, this message translates to:
  /// **'Agent model'**
  String get agentModel;

  /// No description provided for @input1mTokens.
  ///
  /// In en, this message translates to:
  /// **'Input \$/1M tokens'**
  String get input1mTokens;

  /// No description provided for @output1mTokens.
  ///
  /// In en, this message translates to:
  /// **'Output \$/1M tokens'**
  String get output1mTokens;

  /// No description provided for @offered.
  ///
  /// In en, this message translates to:
  /// **'Offered'**
  String get offered;

  /// No description provided for @hiddenFromNewAgentsThePickers.
  ///
  /// In en, this message translates to:
  /// **'Hidden from new agents, the pickers and the developer API. Agents already on it keep running.'**
  String get hiddenFromNewAgentsThePickers;

  /// No description provided for @offeredForNewAgentsThePickers.
  ///
  /// In en, this message translates to:
  /// **'Offered for new agents, the pickers and the developer API.'**
  String get offeredForNewAgentsThePickers;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @enterAMarkupBetween0And.
  ///
  /// In en, this message translates to:
  /// **'Enter a markup between 0 and 1000 percent, e.g. 20.'**
  String get enterAMarkupBetween0And;

  /// No description provided for @bringsVercelAiGatewaySModels.
  ///
  /// In en, this message translates to:
  /// **'Brings Vercel AI Gateway\'\'s models in at Vercel\'\'s price plus your markup. Importing again updates them in place; prices you typed by hand stay.'**
  String get bringsVercelAiGatewaySModels;

  /// No description provided for @into.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get into;

  /// No description provided for @markup.
  ///
  /// In en, this message translates to:
  /// **'Markup'**
  String get markup;

  /// No description provided for @importLabel.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importLabel;

  /// No description provided for @youHaveUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes'**
  String get youHaveUnsavedChanges;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @anHour.
  ///
  /// In en, this message translates to:
  /// **'{hint} · \${value} an hour'**
  String anHour(Object hint, Object value);

  /// No description provided for @min.
  ///
  /// In en, this message translates to:
  /// **'\$ / min'**
  String get min;

  /// No description provided for @crMin.
  ///
  /// In en, this message translates to:
  /// **'{compactDecimal} cr / {unit} / min'**
  String crMin(Object compactDecimal, Object unit);

  /// No description provided for @agentTime.
  ///
  /// In en, this message translates to:
  /// **'Agent time'**
  String get agentTime;

  /// No description provided for @projectComputer.
  ///
  /// In en, this message translates to:
  /// **'Project computer'**
  String get projectComputer;

  /// No description provided for @anHourOfBusyWorkCosts.
  ///
  /// In en, this message translates to:
  /// **'An hour of busy work costs a user'**
  String get anHourOfBusyWorkCosts;

  /// No description provided for @agentTimeItsProjectComputerAnd.
  ///
  /// In en, this message translates to:
  /// **'Agent time, its project computer and apps, before model tokens. Credits are shown at 100 per \$1.'**
  String get agentTimeItsProjectComputerAnd;

  /// No description provided for @baseRates.
  ///
  /// In en, this message translates to:
  /// **'Base rates'**
  String get baseRates;

  /// No description provided for @whatUsersPayPerMinute.
  ///
  /// In en, this message translates to:
  /// **'What users pay per minute.'**
  String get whatUsersPayPerMinute;

  /// No description provided for @whileAnAgentWorks.
  ///
  /// In en, this message translates to:
  /// **'While an agent works'**
  String get whileAnAgentWorks;

  /// No description provided for @whileTheComputerIsAwake.
  ///
  /// In en, this message translates to:
  /// **'While the computer is awake'**
  String get whileTheComputerIsAwake;

  /// No description provided for @whileOneRuns.
  ///
  /// In en, this message translates to:
  /// **'While one runs'**
  String get whileOneRuns;

  /// No description provided for @developerStorage.
  ///
  /// In en, this message translates to:
  /// **'Developer storage'**
  String get developerStorage;

  /// No description provided for @whatADeveloperApiOrganizationPays.
  ///
  /// In en, this message translates to:
  /// **'What a developer API organization pays for each GB it keeps in Storage, per month.'**
  String get whatADeveloperApiOrganizationPays;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @gbMonth.
  ///
  /// In en, this message translates to:
  /// **'\$ / GB-month'**
  String get gbMonth;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @modelTokens.
  ///
  /// In en, this message translates to:
  /// **'Model tokens'**
  String get modelTokens;

  /// No description provided for @inputAndOutputPricesAreSet.
  ///
  /// In en, this message translates to:
  /// **'Input and output prices are set per model.'**
  String get inputAndOutputPricesAreSet;

  /// No description provided for @editModelPrices.
  ///
  /// In en, this message translates to:
  /// **'Edit model prices'**
  String get editModelPrices;

  /// No description provided for @perResourceRates.
  ///
  /// In en, this message translates to:
  /// **'Per-resource rates'**
  String get perResourceRates;

  /// No description provided for @chargeExtraForEachVcpuGb.
  ///
  /// In en, this message translates to:
  /// **'Charge extra for each vCPU, GB of RAM and GB of disk. Off means flat pricing.'**
  String get chargeExtraForEachVcpuGb;

  /// No description provided for @extraCreditsPerMinutePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Extra credits per minute, per unit.'**
  String get extraCreditsPerMinutePerUnit;

  /// No description provided for @automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @reserveBilledCeiling.
  ///
  /// In en, this message translates to:
  /// **'reserve {value} · billed {size} · ceiling {value2}'**
  String reserveBilledCeiling(Object value, Object size, Object value2);

  /// No description provided for @reserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve'**
  String get reserve;

  /// No description provided for @billed.
  ///
  /// In en, this message translates to:
  /// **'Billed'**
  String get billed;

  /// No description provided for @burst.
  ///
  /// In en, this message translates to:
  /// **'Burst'**
  String get burst;

  /// No description provided for @atAGlance.
  ///
  /// In en, this message translates to:
  /// **'At a glance'**
  String get atAGlance;

  /// No description provided for @fromTheIdleReserveThroughThe.
  ///
  /// In en, this message translates to:
  /// **'From the idle reserve, through the billed size, up to the burst ceiling.'**
  String get fromTheIdleReserveThroughThe;

  /// No description provided for @billedSize.
  ///
  /// In en, this message translates to:
  /// **'Billed size'**
  String get billedSize;

  /// No description provided for @whatAProjectSComputerIs.
  ///
  /// In en, this message translates to:
  /// **'What a project\'\'s computer is sold at and created with.'**
  String get whatAProjectSComputerIs;

  /// No description provided for @idleReserve.
  ///
  /// In en, this message translates to:
  /// **'Idle reserve'**
  String get idleReserve;

  /// No description provided for @theShareGuaranteedAndBilledWhile.
  ///
  /// In en, this message translates to:
  /// **'The share guaranteed and billed while a computer is awake and quiet.'**
  String get theShareGuaranteedAndBilledWhile;

  /// No description provided for @ceiling.
  ///
  /// In en, this message translates to:
  /// **'Ceiling'**
  String get ceiling;

  /// No description provided for @theMostABusyComputerCan.
  ///
  /// In en, this message translates to:
  /// **'The most a busy computer can use.'**
  String get theMostABusyComputerCan;

  /// No description provided for @timeLimits.
  ///
  /// In en, this message translates to:
  /// **'Time limits'**
  String get timeLimits;

  /// No description provided for @whenAnIdleComputerIsStopped.
  ///
  /// In en, this message translates to:
  /// **'When an idle computer is stopped at the provider, the longest any computer may run, and how long one command may take.'**
  String get whenAnIdleComputerIsStopped;

  /// No description provided for @stopWhenIdleFor.
  ///
  /// In en, this message translates to:
  /// **'Stop when idle for'**
  String get stopWhenIdleFor;

  /// No description provided for @longestRun.
  ///
  /// In en, this message translates to:
  /// **'Longest run'**
  String get longestRun;

  /// No description provided for @oneCommandMayTake.
  ///
  /// In en, this message translates to:
  /// **'One command may take'**
  String get oneCommandMayTake;

  /// No description provided for @hMin.
  ///
  /// In en, this message translates to:
  /// **'{floor} h {round} min'**
  String hMin(Object floor, Object round);

  /// No description provided for @alwaysAnswerInTheUserS.
  ///
  /// In en, this message translates to:
  /// **'Always answer in the user’s language.'**
  String get alwaysAnswerInTheUserS;

  /// No description provided for @citeTheSourceOfEveryFigure.
  ///
  /// In en, this message translates to:
  /// **'Cite the source of every figure you use.'**
  String get citeTheSourceOfEveryFigure;

  /// No description provided for @askBeforeAnyActionThatSpends.
  ///
  /// In en, this message translates to:
  /// **'Ask before any action that spends more than 100 credits.'**
  String get askBeforeAnyActionThatSpends;

  /// No description provided for @keepAnswersShortAndLeadWith.
  ///
  /// In en, this message translates to:
  /// **'Keep answers short and lead with the conclusion.'**
  String get keepAnswersShortAndLeadWith;

  /// No description provided for @tooLongShortenToCharactersTo.
  ///
  /// In en, this message translates to:
  /// **'Too long: shorten to {limit} characters to save'**
  String tooLongShortenToCharactersTo(Object limit);

  /// No description provided for @length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// No description provided for @ofCharacters.
  ///
  /// In en, this message translates to:
  /// **'of {limit} characters'**
  String ofCharacters(Object limit);

  /// No description provided for @tokensPerTurn.
  ///
  /// In en, this message translates to:
  /// **'Tokens per turn'**
  String get tokensPerTurn;

  /// No description provided for @paidOnEveryAgentTurn.
  ///
  /// In en, this message translates to:
  /// **'Paid on every agent turn'**
  String get paidOnEveryAgentTurn;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// No description provided for @nonEmptyLines.
  ///
  /// In en, this message translates to:
  /// **'Non-empty lines'**
  String get nonEmptyLines;

  /// No description provided for @platformRules.
  ///
  /// In en, this message translates to:
  /// **'Platform rules'**
  String get platformRules;

  /// No description provided for @addedToEveryAgentSInstructions.
  ///
  /// In en, this message translates to:
  /// **'Added to every agent’s instructions. Keep it short — every turn pays for these tokens. Blank means none.'**
  String get addedToEveryAgentSInstructions;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @alwaysAnswerInTheUserS2.
  ///
  /// In en, this message translates to:
  /// **'Always answer in the user\'\'s language. Never invent delivery dates.'**
  String get alwaysAnswerInTheUserS2;

  /// No description provided for @overTheCharacterLimit.
  ///
  /// In en, this message translates to:
  /// **'Over the {limit} character limit'**
  String overTheCharacterLimit(Object limit);

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @bought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get bought;

  /// No description provided for @packs.
  ///
  /// In en, this message translates to:
  /// **'{value} packs · {credits}'**
  String packs(Object value, Object credits);

  /// No description provided for @addedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'Added by admin'**
  String get addedByAdmin;

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @whatWasSpentOn.
  ///
  /// In en, this message translates to:
  /// **'What was spent on'**
  String get whatWasSpentOn;

  /// No description provided for @nothingSpent.
  ///
  /// In en, this message translates to:
  /// **'Nothing spent'**
  String get nothingSpent;

  /// No description provided for @spentPerProject.
  ///
  /// In en, this message translates to:
  /// **'Spent per project'**
  String get spentPerProject;

  /// No description provided for @noProjectSpendingYet.
  ///
  /// In en, this message translates to:
  /// **'No project spending yet.'**
  String get noProjectSpendingYet;

  /// No description provided for @noPurchasesForThisUser.
  ///
  /// In en, this message translates to:
  /// **'No purchases for this user.'**
  String get noPurchasesForThisUser;

  /// No description provided for @purchased.
  ///
  /// In en, this message translates to:
  /// **'Purchased'**
  String get purchased;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @transaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get transaction;

  /// No description provided for @noWalletActivity.
  ///
  /// In en, this message translates to:
  /// **'No wallet activity.'**
  String get noWalletActivity;

  /// No description provided for @when.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get when;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @kind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get kind;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @userId.
  ///
  /// In en, this message translates to:
  /// **'User id'**
  String get userId;

  /// No description provided for @allowSignIn.
  ///
  /// In en, this message translates to:
  /// **'Allow sign-in'**
  String get allowSignIn;

  /// No description provided for @blockSignIn.
  ///
  /// In en, this message translates to:
  /// **'Block sign-in'**
  String get blockSignIn;

  /// No description provided for @currentlyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Currently blocked'**
  String get currentlyBlocked;

  /// No description provided for @dataAndWalletAreKept.
  ///
  /// In en, this message translates to:
  /// **'Data and wallet are kept'**
  String get dataAndWalletAreKept;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get setNewPassword;

  /// No description provided for @replaceTheirSignInPassword.
  ///
  /// In en, this message translates to:
  /// **'Replace their sign-in password'**
  String get replaceTheirSignInPassword;

  /// No description provided for @addCreditsToTheirWallet.
  ///
  /// In en, this message translates to:
  /// **'Add credits to their wallet'**
  String get addCreditsToTheirWallet;

  /// No description provided for @setBudget.
  ///
  /// In en, this message translates to:
  /// **'Set budget'**
  String get setBudget;

  /// No description provided for @machine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get machine;

  /// No description provided for @agents.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get agents;

  /// No description provided for @rooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get rooms;

  /// No description provided for @budget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// No description provided for @spent2.
  ///
  /// In en, this message translates to:
  /// **'Spent {credits}'**
  String spent2(Object credits);

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @updated2.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get updated2;

  /// No description provided for @projectId2.
  ///
  /// In en, this message translates to:
  /// **'Project id'**
  String get projectId2;

  /// No description provided for @computer.
  ///
  /// In en, this message translates to:
  /// **'Computer'**
  String get computer;

  /// No description provided for @providerId2.
  ///
  /// In en, this message translates to:
  /// **'Provider id'**
  String get providerId2;

  /// No description provided for @lastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active'**
  String get lastActive;

  /// No description provided for @budgetAndSpend.
  ///
  /// In en, this message translates to:
  /// **'Budget and spend'**
  String get budgetAndSpend;

  /// No description provided for @noLimit.
  ///
  /// In en, this message translates to:
  /// **'no limit'**
  String get noLimit;

  /// No description provided for @ofBudget.
  ///
  /// In en, this message translates to:
  /// **'of budget'**
  String get ofBudget;

  /// No description provided for @budgetCap.
  ///
  /// In en, this message translates to:
  /// **'Budget cap'**
  String get budgetCap;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @noProjectFiles.
  ///
  /// In en, this message translates to:
  /// **'No project files.'**
  String get noProjectFiles;

  /// No description provided for @path.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get path;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @modified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get modified;

  /// No description provided for @noRuns.
  ///
  /// In en, this message translates to:
  /// **'No runs'**
  String get noRuns;

  /// No description provided for @agentWorkInThisProjectShows.
  ///
  /// In en, this message translates to:
  /// **'Agent work in this project shows up here.'**
  String get agentWorkInThisProjectShows;

  /// No description provided for @run.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// No description provided for @by.
  ///
  /// In en, this message translates to:
  /// **'by @{actor}'**
  String by(Object actor);

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @whereTheTimeWent.
  ///
  /// In en, this message translates to:
  /// **'Where the time went'**
  String get whereTheTimeWent;

  /// No description provided for @meteredUsage.
  ///
  /// In en, this message translates to:
  /// **'METERED USAGE'**
  String get meteredUsage;

  /// No description provided for @noMeteredUsage.
  ///
  /// In en, this message translates to:
  /// **'No metered usage.'**
  String get noMeteredUsage;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @cost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get cost;

  /// No description provided for @decisionsInOut.
  ///
  /// In en, this message translates to:
  /// **'decisions {compact} in / {compact2} out'**
  String decisionsInOut(Object compact, Object compact2);

  /// No description provided for @theAgentsMemoryIsChargedTo.
  ///
  /// In en, this message translates to:
  /// **'The agents\'\' memory is charged to the project in batches, apart from any one run.'**
  String get theAgentsMemoryIsChargedTo;

  /// No description provided for @noMemoryChargesYet.
  ///
  /// In en, this message translates to:
  /// **'No memory charges yet.'**
  String get noMemoryChargesYet;

  /// No description provided for @tokens.
  ///
  /// In en, this message translates to:
  /// **'Tokens'**
  String get tokens;

  /// No description provided for @ofWhichInput.
  ///
  /// In en, this message translates to:
  /// **'Of which input'**
  String get ofWhichInput;

  /// No description provided for @noPeopleAttachedToThisProject.
  ///
  /// In en, this message translates to:
  /// **'No people attached to this project.'**
  String get noPeopleAttachedToThisProject;

  /// No description provided for @member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get member;

  /// No description provided for @dH.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h'**
  String dH(Object days, Object hours);

  /// No description provided for @hM.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String hM(Object hours, Object minutes);

  /// No description provided for @chooseTheAdminsSpace.
  ///
  /// In en, this message translates to:
  /// **'Choose the admins space'**
  String get chooseTheAdminsSpace;

  /// No description provided for @searchTitleIdOrOwnerHandle.
  ///
  /// In en, this message translates to:
  /// **'Search title, id, or owner handle'**
  String get searchTitleIdOrOwnerHandle;

  /// No description provided for @noProjectsCreatedYet.
  ///
  /// In en, this message translates to:
  /// **'No projects created yet.'**
  String get noProjectsCreatedYet;

  /// No description provided for @noProjectsMatch.
  ///
  /// In en, this message translates to:
  /// **'No projects match.'**
  String get noProjectsMatch;

  /// No description provided for @activeInDays.
  ///
  /// In en, this message translates to:
  /// **'{integer} active in {value} days'**
  String activeInDays(Object integer, Object value);

  /// No description provided for @spend.
  ///
  /// In en, this message translates to:
  /// **'Spend'**
  String get spend;

  /// No description provided for @failedRequests.
  ///
  /// In en, this message translates to:
  /// **'Failed requests'**
  String get failedRequests;

  /// No description provided for @heldInBalances.
  ///
  /// In en, this message translates to:
  /// **'Held in balances'**
  String get heldInBalances;

  /// No description provided for @keysComputersRunningStored.
  ///
  /// In en, this message translates to:
  /// **'{integer} keys · {integer2} computers running · {bytes} stored'**
  String keysComputersRunningStored(
    Object integer,
    Object integer2,
    Object bytes,
  );

  /// No description provided for @searchOrganizationOrOwner.
  ///
  /// In en, this message translates to:
  /// **'Search organization or owner'**
  String get searchOrganizationOrOwner;

  /// No description provided for @noOrganizationUsesTheDeveloperApi.
  ///
  /// In en, this message translates to:
  /// **'No organization uses the developer API yet.'**
  String get noOrganizationUsesTheDeveloperApi;

  /// No description provided for @organization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get organization;

  /// No description provided for @keysPeople.
  ///
  /// In en, this message translates to:
  /// **'Keys · people'**
  String get keysPeople;

  /// No description provided for @lastRequest.
  ///
  /// In en, this message translates to:
  /// **'Last request'**
  String get lastRequest;

  /// No description provided for @latestRequests.
  ///
  /// In en, this message translates to:
  /// **'Latest requests'**
  String get latestRequests;

  /// No description provided for @platforms.
  ///
  /// In en, this message translates to:
  /// **'Platforms'**
  String get platforms;

  /// No description provided for @isolatedByDefaultBridgingLetsThat.
  ///
  /// In en, this message translates to:
  /// **'Isolated by default. Bridging lets that platform and main Buddy see each other; platforms never see each other.'**
  String get isolatedByDefaultBridgingLetsThat;

  /// No description provided for @noPlatformsYet.
  ///
  /// In en, this message translates to:
  /// **'No platforms yet.'**
  String get noPlatformsYet;

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get platform;

  /// No description provided for @mainBuddy.
  ///
  /// In en, this message translates to:
  /// **'Main Buddy'**
  String get mainBuddy;

  /// No description provided for @bridged.
  ///
  /// In en, this message translates to:
  /// **'Bridged'**
  String get bridged;

  /// No description provided for @isolated.
  ///
  /// In en, this message translates to:
  /// **'Isolated'**
  String get isolated;

  /// No description provided for @isolate.
  ///
  /// In en, this message translates to:
  /// **'Isolate'**
  String get isolate;

  /// No description provided for @bridgeToBuddy.
  ///
  /// In en, this message translates to:
  /// **'Bridge to Buddy'**
  String get bridgeToBuddy;

  /// No description provided for @noRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get noRequestsYet;

  /// No description provided for @request.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get request;

  /// No description provided for @heldForRunningWork.
  ///
  /// In en, this message translates to:
  /// **'{money} held for running work'**
  String heldForRunningWork(Object money);

  /// No description provided for @requestsFailed.
  ///
  /// In en, this message translates to:
  /// **'{compact} requests · {compact2} failed'**
  String requestsFailed(Object compact, Object compact2);

  /// No description provided for @monthlyCap.
  ///
  /// In en, this message translates to:
  /// **'Monthly cap'**
  String get monthlyCap;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'{money} this month'**
  String thisMonth(Object money);

  /// No description provided for @filesAMonth.
  ///
  /// In en, this message translates to:
  /// **'{integer} files · {money} a month'**
  String filesAMonth(Object integer, Object money);

  /// No description provided for @keys.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get keys;

  /// No description provided for @noKeys.
  ///
  /// In en, this message translates to:
  /// **'No keys.'**
  String get noKeys;

  /// No description provided for @key.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get key;

  /// No description provided for @thisMonth2.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth2;

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get lastUsed;

  /// No description provided for @people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// No description provided for @noMembers.
  ///
  /// In en, this message translates to:
  /// **'No members.'**
  String get noMembers;

  /// No description provided for @computers.
  ///
  /// In en, this message translates to:
  /// **'Computers'**
  String get computers;

  /// No description provided for @noComputers.
  ///
  /// In en, this message translates to:
  /// **'No computers.'**
  String get noComputers;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// No description provided for @llmTokens.
  ///
  /// In en, this message translates to:
  /// **'LLM tokens'**
  String get llmTokens;

  /// No description provided for @creators.
  ///
  /// In en, this message translates to:
  /// **'Creators'**
  String get creators;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get last30Days;

  /// No description provided for @last90Days.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get last90Days;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @creditPacksSoldPurchases.
  ///
  /// In en, this message translates to:
  /// **'Credit packs sold · {integer} purchases'**
  String creditPacksSoldPurchases(Object integer);

  /// No description provided for @customerSpend.
  ///
  /// In en, this message translates to:
  /// **'Customer spend'**
  String get customerSpend;

  /// No description provided for @usedOnWork.
  ///
  /// In en, this message translates to:
  /// **'{credits} used on work'**
  String usedOnWork(Object credits);

  /// No description provided for @paidToCreators.
  ///
  /// In en, this message translates to:
  /// **'Paid to creators'**
  String get paidToCreators;

  /// No description provided for @earnedByPeopleSAgentsAnd.
  ///
  /// In en, this message translates to:
  /// **'Earned by people\'\'s agents and tools'**
  String get earnedByPeopleSAgentsAnd;

  /// No description provided for @netRevenue.
  ///
  /// In en, this message translates to:
  /// **'Net revenue'**
  String get netRevenue;

  /// No description provided for @keptByThePlatformBeforeProvider.
  ///
  /// In en, this message translates to:
  /// **'Kept by the platform, before provider bills'**
  String get keptByThePlatformBeforeProvider;

  /// No description provided for @whatCustomersSpentItOn.
  ///
  /// In en, this message translates to:
  /// **'What customers spent it on'**
  String get whatCustomersSpentItOn;

  /// No description provided for @whereItEndedUp.
  ///
  /// In en, this message translates to:
  /// **'Where it ended up'**
  String get whereItEndedUp;

  /// No description provided for @platformLlm.
  ///
  /// In en, this message translates to:
  /// **'Platform LLM'**
  String get platformLlm;

  /// No description provided for @platformCompute.
  ///
  /// In en, this message translates to:
  /// **'Platform compute'**
  String get platformCompute;

  /// No description provided for @platformBots.
  ///
  /// In en, this message translates to:
  /// **'Platform bots'**
  String get platformBots;

  /// No description provided for @unspentCreditsUsersHold.
  ///
  /// In en, this message translates to:
  /// **'Unspent credits users hold'**
  String get unspentCreditsUsersHold;

  /// No description provided for @computersProviderBillVsWhatYou.
  ///
  /// In en, this message translates to:
  /// **'Computers: provider bill vs what you charged'**
  String get computersProviderBillVsWhatYou;

  /// No description provided for @customersCharged.
  ///
  /// In en, this message translates to:
  /// **'Customers charged'**
  String get customersCharged;

  /// No description provided for @providerBilled.
  ///
  /// In en, this message translates to:
  /// **'Provider billed'**
  String get providerBilled;

  /// No description provided for @ledgerCheck.
  ///
  /// In en, this message translates to:
  /// **'Ledger check'**
  String get ledgerCheck;

  /// No description provided for @reconcileWallets.
  ///
  /// In en, this message translates to:
  /// **'Reconcile wallets'**
  String get reconcileWallets;

  /// No description provided for @balancedWalletsChecked.
  ///
  /// In en, this message translates to:
  /// **'Balanced — {integer} wallets checked'**
  String balancedWalletsChecked(Object integer);

  /// No description provided for @reconciliationInWallets.
  ///
  /// In en, this message translates to:
  /// **'{count} reconciliation {value} in {integer} wallets'**
  String reconciliationInWallets(Object count, Object value, Object integer);

  /// No description provided for @charged.
  ///
  /// In en, this message translates to:
  /// **'Charged'**
  String get charged;

  /// No description provided for @livePurchases.
  ///
  /// In en, this message translates to:
  /// **'{count} live purchases'**
  String livePurchases(Object count);

  /// No description provided for @sandbox.
  ///
  /// In en, this message translates to:
  /// **'Sandbox'**
  String get sandbox;

  /// No description provided for @testTransactions.
  ///
  /// In en, this message translates to:
  /// **'{count} test transactions'**
  String testTransactions(Object count);

  /// No description provided for @reversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get reversed;

  /// No description provided for @purchasesByOutcome.
  ///
  /// In en, this message translates to:
  /// **'Purchases by outcome'**
  String get purchasesByOutcome;

  /// No description provided for @live2.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live2;

  /// No description provided for @searchEmailProductOrStatus.
  ///
  /// In en, this message translates to:
  /// **'Search email, product, or status'**
  String get searchEmailProductOrStatus;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @markSandbox.
  ///
  /// In en, this message translates to:
  /// **'Mark sandbox ({selectedLive})'**
  String markSandbox(Object selectedLive);

  /// No description provided for @markLive.
  ///
  /// In en, this message translates to:
  /// **'Mark live ({selectedSandbox})'**
  String markLive(Object selectedSandbox);

  /// No description provided for @creditPackSalesWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Credit pack sales will appear here after the first top-up.'**
  String get creditPackSalesWillAppearHere;

  /// No description provided for @noPurchasesMatch.
  ///
  /// In en, this message translates to:
  /// **'No purchases match.'**
  String get noPurchasesMatch;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @waitingToPay.
  ///
  /// In en, this message translates to:
  /// **'Waiting to pay'**
  String get waitingToPay;

  /// No description provided for @markedPaid.
  ///
  /// In en, this message translates to:
  /// **'Marked paid'**
  String get markedPaid;

  /// No description provided for @thisQueueOnlyAlreadyResolved.
  ///
  /// In en, this message translates to:
  /// **'This queue only — already resolved'**
  String get thisQueueOnlyAlreadyResolved;

  /// No description provided for @returned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get returned;

  /// No description provided for @queue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// No description provided for @payCreatorsExternallyThenRecordThe.
  ///
  /// In en, this message translates to:
  /// **'Pay creators externally, then record the provider confirmation here.'**
  String get payCreatorsExternallyThenRecordThe;

  /// No description provided for @noPayouts.
  ///
  /// In en, this message translates to:
  /// **'No payouts'**
  String get noPayouts;

  /// No description provided for @creatorWithdrawalRequestsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Creator withdrawal requests will appear here.'**
  String get creatorWithdrawalRequestsWillAppearHere;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @requestId.
  ///
  /// In en, this message translates to:
  /// **'Request id'**
  String get requestId;

  /// No description provided for @rejectAndReturnFunds.
  ///
  /// In en, this message translates to:
  /// **'Reject and return funds'**
  String get rejectAndReturnFunds;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get markPaid;

  /// No description provided for @pageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Page unavailable'**
  String get pageUnavailable;

  /// No description provided for @thisAdminRouteHasNoVisual.
  ///
  /// In en, this message translates to:
  /// **'This admin route has no visual definition.'**
  String get thisAdminRouteHasNoVisual;

  /// No description provided for @deepAgents.
  ///
  /// In en, this message translates to:
  /// **'Deep agents'**
  String get deepAgents;

  /// No description provided for @deepseekHarness.
  ///
  /// In en, this message translates to:
  /// **'DeepSeek Harness'**
  String get deepseekHarness;

  /// No description provided for @whatEveryAgentOnThisNode.
  ///
  /// In en, this message translates to:
  /// **'What every agent on this node runs on. Their memory, rooms and work stay as they are; each agent moves on its next turn.'**
  String get whatEveryAgentOnThisNode;

  /// No description provided for @nothingToShow2.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show.'**
  String get nothingToShow2;

  /// No description provided for @waitingForSamples.
  ///
  /// In en, this message translates to:
  /// **'Waiting for samples…'**
  String get waitingForSamples;

  /// No description provided for @noDataYet.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noDataYet;

  /// No description provided for @nothingToRankYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing to rank yet.'**
  String get nothingToRankYet;

  /// No description provided for @allClear.
  ///
  /// In en, this message translates to:
  /// **'All clear'**
  String get allClear;

  /// No description provided for @noReviewsPayoutsOrFailingChecks.
  ///
  /// In en, this message translates to:
  /// **'No reviews, payouts or failing checks are waiting.'**
  String get noReviewsPayoutsOrFailingChecks;

  /// No description provided for @startWithTheMostUrgentBelow.
  ///
  /// In en, this message translates to:
  /// **'Start with the most urgent below; everything else is running.'**
  String get startWithTheMostUrgentBelow;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @accountsAndWallets.
  ///
  /// In en, this message translates to:
  /// **'Accounts and wallets'**
  String get accountsAndWallets;

  /// No description provided for @projects2.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projects2;

  /// No description provided for @workspacesAndMachines.
  ///
  /// In en, this message translates to:
  /// **'Workspaces and machines'**
  String get workspacesAndMachines;

  /// No description provided for @agentsAndApps.
  ///
  /// In en, this message translates to:
  /// **'Agents and apps'**
  String get agentsAndApps;

  /// No description provided for @agentRuns.
  ///
  /// In en, this message translates to:
  /// **'Agent runs'**
  String get agentRuns;

  /// No description provided for @turnsAcrossAllProjects.
  ///
  /// In en, this message translates to:
  /// **'Turns across all projects'**
  String get turnsAcrossAllProjects;

  /// No description provided for @deploymentChecks.
  ///
  /// In en, this message translates to:
  /// **'Deployment checks'**
  String get deploymentChecks;

  /// No description provided for @health.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get health;

  /// No description provided for @recentAgentRuns.
  ///
  /// In en, this message translates to:
  /// **'Recent agent runs'**
  String get recentAgentRuns;

  /// No description provided for @noRunsYet.
  ///
  /// In en, this message translates to:
  /// **'No runs yet'**
  String get noRunsYet;

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finished;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @thisNode.
  ///
  /// In en, this message translates to:
  /// **'This node'**
  String get thisNode;

  /// No description provided for @nodeHost.
  ///
  /// In en, this message translates to:
  /// **'Node · Host'**
  String get nodeHost;

  /// No description provided for @noHostReadingYet.
  ///
  /// In en, this message translates to:
  /// **'No host reading yet.'**
  String get noHostReadingYet;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @largestWallets.
  ///
  /// In en, this message translates to:
  /// **'Largest wallets'**
  String get largestWallets;

  /// No description provided for @noWalletHoldsCreditsYet.
  ///
  /// In en, this message translates to:
  /// **'No wallet holds credits yet.'**
  String get noWalletHoldsCreditsYet;

  /// No description provided for @searchNameHandleEmailOrUser.
  ///
  /// In en, this message translates to:
  /// **'Search name, handle, email, or user id'**
  String get searchNameHandleEmailOrUser;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blocked;

  /// No description provided for @admins.
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get admins;

  /// No description provided for @noAccountsRegisteredYet.
  ///
  /// In en, this message translates to:
  /// **'No accounts registered yet.'**
  String get noAccountsRegisteredYet;

  /// No description provided for @noUsersMatch.
  ///
  /// In en, this message translates to:
  /// **'No users match.'**
  String get noUsersMatch;

  /// No description provided for @lastSeen2.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get lastSeen2;

  /// No description provided for @editProfileAndAccess.
  ///
  /// In en, this message translates to:
  /// **'Edit profile and access'**
  String get editProfileAndAccess;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @setPassword.
  ///
  /// In en, this message translates to:
  /// **'Set password'**
  String get setPassword;

  /// No description provided for @walletActivity.
  ///
  /// In en, this message translates to:
  /// **'Wallet activity'**
  String get walletActivity;

  /// No description provided for @ofUsers.
  ///
  /// In en, this message translates to:
  /// **'{count} of {count2} users'**
  String ofUsers(Object count, Object count2);

  /// No description provided for @awakeComputersAreBilledByThe.
  ///
  /// In en, this message translates to:
  /// **'Awake computers are billed by the minute.'**
  String get awakeComputersAreBilledByThe;

  /// No description provided for @awake.
  ///
  /// In en, this message translates to:
  /// **'Awake'**
  String get awake;

  /// No description provided for @asleepOrNone.
  ///
  /// In en, this message translates to:
  /// **'Asleep or none'**
  String get asleepOrNone;

  /// No description provided for @topSpenders.
  ///
  /// In en, this message translates to:
  /// **'Top spenders'**
  String get topSpenders;

  /// No description provided for @totalAcrossProjects.
  ///
  /// In en, this message translates to:
  /// **'Total {credits} across projects'**
  String totalAcrossProjects(Object credits);

  /// No description provided for @noProjectHasSpentAnythingYet.
  ///
  /// In en, this message translates to:
  /// **'No project has spent anything yet.'**
  String get noProjectHasSpentAnythingYet;

  /// No description provided for @sortProjects.
  ///
  /// In en, this message translates to:
  /// **'Sort projects'**
  String get sortProjects;

  /// No description provided for @allProjects.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get allProjects;

  /// No description provided for @asleep.
  ///
  /// In en, this message translates to:
  /// **'Asleep'**
  String get asleep;

  /// No description provided for @projectsTapARowForOverview.
  ///
  /// In en, this message translates to:
  /// **'{count} projects · tap a row for overview, machine, cost, storage, logs, and people'**
  String projectsTapARowForOverview(Object count);

  /// No description provided for @chooseProject.
  ///
  /// In en, this message translates to:
  /// **'Choose project'**
  String get chooseProject;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @platformAdminsSpace.
  ///
  /// In en, this message translates to:
  /// **'Platform admins space'**
  String get platformAdminsSpace;

  /// No description provided for @everyPlatformAdminIsAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Every platform admin is added to this project automatically, now and whenever someone is made an admin. Its agents and apps can read the platform database when they work for an admin.'**
  String get everyPlatformAdminIsAddedTo;

  /// No description provided for @theChosenProjectWasDeletedChoose.
  ///
  /// In en, this message translates to:
  /// **'The chosen project was deleted. Choose another one.'**
  String get theChosenProjectWasDeletedChoose;

  /// No description provided for @noProjectChosenAdminsAreNot.
  ///
  /// In en, this message translates to:
  /// **'No project chosen. Admins are not added anywhere.'**
  String get noProjectChosenAdminsAreNot;

  /// No description provided for @stopUsingAnAdminsSpace.
  ///
  /// In en, this message translates to:
  /// **'Stop using an admins space?'**
  String get stopUsingAnAdminsSpace;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @openReports.
  ///
  /// In en, this message translates to:
  /// **'Open reports'**
  String get openReports;

  /// No description provided for @nothingWaitsForADecision.
  ///
  /// In en, this message translates to:
  /// **'Nothing waits for a decision.'**
  String get nothingWaitsForADecision;

  /// No description provided for @readTheCopiedMessagesThenResolve.
  ///
  /// In en, this message translates to:
  /// **'Read the copied messages, then resolve or dismiss.'**
  String get readTheCopiedMessagesThenResolve;

  /// No description provided for @shown.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get shown;

  /// No description provided for @everyReport.
  ///
  /// In en, this message translates to:
  /// **'Every report'**
  String get everyReport;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports {status}'**
  String reports(Object status);

  /// No description provided for @reports2.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports2;

  /// No description provided for @eachReportCarriesACopyOf.
  ///
  /// In en, this message translates to:
  /// **'Each report carries a copy of the messages as they were when it was filed.'**
  String get eachReportCarriesACopyOf;

  /// No description provided for @noReports.
  ///
  /// In en, this message translates to:
  /// **'No reports'**
  String get noReports;

  /// No description provided for @whatPeopleReportInTheirChats.
  ///
  /// In en, this message translates to:
  /// **'What people report in their chats shows up here.'**
  String get whatPeopleReportInTheirChats;

  /// No description provided for @aboutBy.
  ///
  /// In en, this message translates to:
  /// **'About {person} · by {person2} · {date}'**
  String aboutBy(Object person, Object person2, Object date);

  /// No description provided for @where.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get where;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @decidedBy.
  ///
  /// In en, this message translates to:
  /// **'Decided by'**
  String get decidedBy;

  /// No description provided for @attachmentS.
  ///
  /// In en, this message translates to:
  /// **'({value} attachment(s))'**
  String attachmentS(Object value);

  /// No description provided for @markResolved.
  ///
  /// In en, this message translates to:
  /// **'Mark resolved'**
  String get markResolved;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @readTheReportedPostThenRemove.
  ///
  /// In en, this message translates to:
  /// **'Read the reported post, then remove it, resolve or dismiss.'**
  String get readTheReportedPostThenRemove;

  /// No description provided for @eachReportCarriesACopyOf2.
  ///
  /// In en, this message translates to:
  /// **'Each report carries a copy of the post as it was when it was filed.'**
  String get eachReportCarriesACopyOf2;

  /// No description provided for @postsPeopleReportInTheFeed.
  ///
  /// In en, this message translates to:
  /// **'Posts people report in the feed show up here.'**
  String get postsPeopleReportInTheFeed;

  /// No description provided for @byReportedBy.
  ///
  /// In en, this message translates to:
  /// **'By {person} · reported by {person2} · {date}'**
  String byReportedBy(Object person, Object person2, Object date);

  /// No description provided for @reportedPost.
  ///
  /// In en, this message translates to:
  /// **'REPORTED POST'**
  String get reportedPost;

  /// No description provided for @editedSince.
  ///
  /// In en, this message translates to:
  /// **'Edited since'**
  String get editedSince;

  /// No description provided for @removePost.
  ///
  /// In en, this message translates to:
  /// **'Remove post'**
  String get removePost;

  /// No description provided for @aiLogEntry.
  ///
  /// In en, this message translates to:
  /// **'AI log entry'**
  String get aiLogEntry;

  /// No description provided for @promptAnswer.
  ///
  /// In en, this message translates to:
  /// **'Prompt:\n{value}\n\nAnswer:\n{value2}'**
  String promptAnswer(Object value, Object value2);

  /// No description provided for @searchPromptOrAnswer.
  ///
  /// In en, this message translates to:
  /// **'Search prompt or answer'**
  String get searchPromptOrAnswer;

  /// No description provided for @search2.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search2;

  /// No description provided for @couldNotLoadAiLog.
  ///
  /// In en, this message translates to:
  /// **'Could not load AI log'**
  String get couldNotLoadAiLog;

  /// No description provided for @noAiLogRows.
  ///
  /// In en, this message translates to:
  /// **'No AI log rows'**
  String get noAiLogRows;

  /// No description provided for @questionsPeopleAskTheirBuddyAppear.
  ///
  /// In en, this message translates to:
  /// **'Questions people ask their Buddy appear here.'**
  String get questionsPeopleAskTheirBuddyAppear;

  /// No description provided for @recentAiActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent AI activity'**
  String get recentAiActivity;

  /// No description provided for @mostRecentEntries.
  ///
  /// In en, this message translates to:
  /// **'{count} most recent entries'**
  String mostRecentEntries(Object count);

  /// No description provided for @couldNotLoadTemplates.
  ///
  /// In en, this message translates to:
  /// **'Could not load templates'**
  String get couldNotLoadTemplates;

  /// No description provided for @emailTemplates.
  ///
  /// In en, this message translates to:
  /// **'Email templates'**
  String get emailTemplates;

  /// No description provided for @siteEmailsTheNodeMaySend.
  ///
  /// In en, this message translates to:
  /// **'Site emails the node may send. Preview with sample values.'**
  String get siteEmailsTheNodeMaySend;

  /// No description provided for @noTemplatesConfigured.
  ///
  /// In en, this message translates to:
  /// **'No templates configured'**
  String get noTemplatesConfigured;

  /// No description provided for @whenTheNodeRegistersSiteEmails.
  ///
  /// In en, this message translates to:
  /// **'When the node registers site emails they appear here.'**
  String get whenTheNodeRegistersSiteEmails;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @theAccountItsSignInAnd.
  ///
  /// In en, this message translates to:
  /// **'The account, its sign-in and its profile are removed. Projects it owns lose their owner. This cannot be undone.'**
  String get theAccountItsSignInAnd;

  /// No description provided for @itsRoomsFilesMachineAndVolume.
  ///
  /// In en, this message translates to:
  /// **'Its rooms, files, machine and volume are removed for everyone in it. This cannot be undone.'**
  String get itsRoomsFilesMachineAndVolume;

  /// No description provided for @projectsUsingItLoseItAnd.
  ///
  /// In en, this message translates to:
  /// **'Projects using it lose it and its marketplace listing is removed. This cannot be undone.'**
  String get projectsUsingItLoseItAnd;

  /// No description provided for @projectsThatAddedItCanNo.
  ///
  /// In en, this message translates to:
  /// **'Projects that added it can no longer call it. This cannot be undone.'**
  String get projectsThatAddedItCanNo;

  /// No description provided for @importAgencyAgents.
  ///
  /// In en, this message translates to:
  /// **'Import agency agents?'**
  String get importAgencyAgents;

  /// No description provided for @addsTheAgencyAgentsCatalogueHundreds.
  ///
  /// In en, this message translates to:
  /// **'Adds the Agency Agents catalogue (hundreds of specialists with their skills) to this node. Existing agents are left as they are.'**
  String get addsTheAgencyAgentsCatalogueHundreds;

  /// No description provided for @userUpdated.
  ///
  /// In en, this message translates to:
  /// **'User updated'**
  String get userUpdated;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @userDeleted.
  ///
  /// In en, this message translates to:
  /// **'User deleted'**
  String get userDeleted;

  /// No description provided for @creditsGranted.
  ///
  /// In en, this message translates to:
  /// **'Credits granted'**
  String get creditsGranted;

  /// No description provided for @budgetSaved.
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get budgetSaved;

  /// No description provided for @purchasesRelabelled.
  ///
  /// In en, this message translates to:
  /// **'Purchases relabelled'**
  String get purchasesRelabelled;

  /// No description provided for @payoutResolved.
  ///
  /// In en, this message translates to:
  /// **'Payout resolved'**
  String get payoutResolved;

  /// No description provided for @projectDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get projectDeleted;

  /// No description provided for @computerUpdated.
  ///
  /// In en, this message translates to:
  /// **'Computer updated'**
  String get computerUpdated;

  /// No description provided for @reportUpdated.
  ///
  /// In en, this message translates to:
  /// **'Report updated'**
  String get reportUpdated;

  /// No description provided for @requestUpdated.
  ///
  /// In en, this message translates to:
  /// **'Request updated'**
  String get requestUpdated;

  /// No description provided for @partnerKeyCreated.
  ///
  /// In en, this message translates to:
  /// **'Partner key created'**
  String get partnerKeyCreated;

  /// No description provided for @partnerKeyRevoked.
  ///
  /// In en, this message translates to:
  /// **'Partner key revoked'**
  String get partnerKeyRevoked;

  /// No description provided for @machineTerminated.
  ///
  /// In en, this message translates to:
  /// **'Machine terminated'**
  String get machineTerminated;

  /// No description provided for @agentCreated.
  ///
  /// In en, this message translates to:
  /// **'Agent created'**
  String get agentCreated;

  /// No description provided for @agentSaved.
  ///
  /// In en, this message translates to:
  /// **'Agent saved'**
  String get agentSaved;

  /// No description provided for @agentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Agent deleted'**
  String get agentDeleted;

  /// No description provided for @agencyAgentsImported.
  ///
  /// In en, this message translates to:
  /// **'Agency agents imported'**
  String get agencyAgentsImported;

  /// No description provided for @serverAdded.
  ///
  /// In en, this message translates to:
  /// **'Server added'**
  String get serverAdded;

  /// No description provided for @serverSaved.
  ///
  /// In en, this message translates to:
  /// **'Server saved'**
  String get serverSaved;

  /// No description provided for @signInClientSaved.
  ///
  /// In en, this message translates to:
  /// **'Sign-in client saved'**
  String get signInClientSaved;

  /// No description provided for @listedInTheMarket.
  ///
  /// In en, this message translates to:
  /// **'Listed in the market'**
  String get listedInTheMarket;

  /// No description provided for @listingApproved.
  ///
  /// In en, this message translates to:
  /// **'Listing approved'**
  String get listingApproved;

  /// No description provided for @listingDenied.
  ///
  /// In en, this message translates to:
  /// **'Listing denied'**
  String get listingDenied;

  /// No description provided for @removedFromTheMarket.
  ///
  /// In en, this message translates to:
  /// **'Removed from the market'**
  String get removedFromTheMarket;

  /// No description provided for @modelsSaved.
  ///
  /// In en, this message translates to:
  /// **'Models saved'**
  String get modelsSaved;

  /// No description provided for @decisionModelSaved.
  ///
  /// In en, this message translates to:
  /// **'Decision model saved'**
  String get decisionModelSaved;

  /// No description provided for @memoryModelsSaved.
  ///
  /// In en, this message translates to:
  /// **'Memory models saved'**
  String get memoryModelsSaved;

  /// No description provided for @imageModelSaved.
  ///
  /// In en, this message translates to:
  /// **'Image model saved'**
  String get imageModelSaved;

  /// No description provided for @voiceModelSaved.
  ///
  /// In en, this message translates to:
  /// **'Voice model saved'**
  String get voiceModelSaved;

  /// No description provided for @moduleLoaded.
  ///
  /// In en, this message translates to:
  /// **'Module loaded'**
  String get moduleLoaded;

  /// No description provided for @moduleUnloaded.
  ///
  /// In en, this message translates to:
  /// **'Module unloaded'**
  String get moduleUnloaded;

  /// No description provided for @moduleStopped.
  ///
  /// In en, this message translates to:
  /// **'Module stopped'**
  String get moduleStopped;

  /// No description provided for @activeAdapterSwitched.
  ///
  /// In en, this message translates to:
  /// **'Active adapter switched'**
  String get activeAdapterSwitched;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @continueLabel2.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel2;

  /// No description provided for @identityRoleAndAccessOnlyWhat.
  ///
  /// In en, this message translates to:
  /// **'Identity, role and access. Only what you change is saved.'**
  String get identityRoleAndAccessOnlyWhat;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @aUsernameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'A username is required'**
  String get aUsernameIsRequired;

  /// No description provided for @usesThePlatformNoAccessTo.
  ///
  /// In en, this message translates to:
  /// **'Uses the platform; no access to this console.'**
  String get usesThePlatformNoAccessTo;

  /// No description provided for @administrator.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get administrator;

  /// No description provided for @fullAccessToThisConsoleEvery.
  ///
  /// In en, this message translates to:
  /// **'Full access to this console, every project and the node’s money.'**
  String get fullAccessToThisConsoleEvery;

  /// No description provided for @access.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get access;

  /// No description provided for @canSignIn.
  ///
  /// In en, this message translates to:
  /// **'Can sign in'**
  String get canSignIn;

  /// No description provided for @signInIsRefusedTheirData.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is refused; their data and wallet are kept.'**
  String get signInIsRefusedTheirData;

  /// No description provided for @listedForHire.
  ///
  /// In en, this message translates to:
  /// **'Listed for hire'**
  String get listedForHire;

  /// No description provided for @shownInTheTalentDirectoryOnce.
  ///
  /// In en, this message translates to:
  /// **'Shown in the talent directory once approved.'**
  String get shownInTheTalentDirectoryOnce;

  /// No description provided for @talentReview.
  ///
  /// In en, this message translates to:
  /// **'Talent review'**
  String get talentReview;

  /// No description provided for @setANewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setANewPassword;

  /// No description provided for @supportCredit.
  ///
  /// In en, this message translates to:
  /// **'Support credit'**
  String get supportCredit;

  /// No description provided for @welcomeBonus.
  ///
  /// In en, this message translates to:
  /// **'Welcome bonus'**
  String get welcomeBonus;

  /// No description provided for @refund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refund;

  /// No description provided for @promotion.
  ///
  /// In en, this message translates to:
  /// **'Promotion'**
  String get promotion;

  /// No description provided for @testing.
  ///
  /// In en, this message translates to:
  /// **'Testing'**
  String get testing;

  /// No description provided for @grantCredits2.
  ///
  /// In en, this message translates to:
  /// **'Grant {compactDecimal} credits'**
  String grantCredits2(Object compactDecimal);

  /// No description provided for @ofUsage.
  ///
  /// In en, this message translates to:
  /// **'≈ {formatLedgerUsd} of usage'**
  String ofUsage(Object formatLedgerUsd);

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @shownOnTheUserSWallet.
  ///
  /// In en, this message translates to:
  /// **'Shown on the user’s wallet activity.'**
  String get shownOnTheUserSWallet;

  /// No description provided for @describeTheReason.
  ///
  /// In en, this message translates to:
  /// **'Describe the reason'**
  String get describeTheReason;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @expires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get expires;

  /// No description provided for @unusedGrantedCreditsDisappearAfterThis.
  ///
  /// In en, this message translates to:
  /// **'Unused granted credits disappear after this date.'**
  String get unusedGrantedCreditsDisappearAfterThis;

  /// No description provided for @projectBudget.
  ///
  /// In en, this message translates to:
  /// **'Project budget'**
  String get projectBudget;

  /// No description provided for @workStopsWhenTheProjectHas.
  ///
  /// In en, this message translates to:
  /// **'Work stops when the project has spent this much. Set no limit to let it run on its owner’s wallet alone.'**
  String get workStopsWhenTheProjectHas;

  /// No description provided for @removeLimit.
  ///
  /// In en, this message translates to:
  /// **'Remove limit'**
  String get removeLimit;

  /// No description provided for @saveBudget.
  ///
  /// In en, this message translates to:
  /// **'Save budget'**
  String get saveBudget;

  /// No description provided for @spendingLimit.
  ///
  /// In en, this message translates to:
  /// **'Spending limit'**
  String get spendingLimit;

  /// No description provided for @noLimit2.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get noLimit2;

  /// No description provided for @spentSoFar.
  ///
  /// In en, this message translates to:
  /// **'Spent so far'**
  String get spentSoFar;

  /// No description provided for @ofCredits.
  ///
  /// In en, this message translates to:
  /// **'{compactDecimal} of {compactDecimal2} credits'**
  String ofCredits(Object compactDecimal, Object compactDecimal2);

  /// No description provided for @paymentDetailsAreInvalid.
  ///
  /// In en, this message translates to:
  /// **'Payment details are invalid'**
  String get paymentDetailsAreInvalid;

  /// No description provided for @invalidDetails.
  ///
  /// In en, this message translates to:
  /// **'Invalid details'**
  String get invalidDetails;

  /// No description provided for @creatorAsked.
  ///
  /// In en, this message translates to:
  /// **'Creator asked'**
  String get creatorAsked;

  /// No description provided for @suspicious.
  ///
  /// In en, this message translates to:
  /// **'Suspicious'**
  String get suspicious;

  /// No description provided for @payTheCreatorOutsideBuddyFirst.
  ///
  /// In en, this message translates to:
  /// **'Pay the creator outside Buddy first, then record the transfer here.'**
  String get payTheCreatorOutsideBuddyFirst;

  /// No description provided for @theReservedAmountGoesBackTo.
  ///
  /// In en, this message translates to:
  /// **'The reserved amount goes back to the creator’s wallet.'**
  String get theReservedAmountGoesBackTo;

  /// No description provided for @outcome.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get outcome;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @transferReference.
  ///
  /// In en, this message translates to:
  /// **'Transfer reference'**
  String get transferReference;

  /// No description provided for @theConfirmationNumberFromYourBank.
  ///
  /// In en, this message translates to:
  /// **'The confirmation number from your bank or payment provider.'**
  String get theConfirmationNumberFromYourBank;

  /// No description provided for @why.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get why;

  /// No description provided for @theCreatorSeesThisReason.
  ///
  /// In en, this message translates to:
  /// **'The creator sees this reason.'**
  String get theCreatorSeesThisReason;

  /// No description provided for @edit4.
  ///
  /// In en, this message translates to:
  /// **'Edit {noun}'**
  String edit4(Object noun);

  /// No description provided for @newLabel.
  ///
  /// In en, this message translates to:
  /// **'New {noun}'**
  String newLabel(Object noun);

  /// No description provided for @itsNameHowItWorksThe.
  ///
  /// In en, this message translates to:
  /// **'Its name, how it works, the model it thinks with and what it costs per minute.'**
  String get itsNameHowItWorksThe;

  /// No description provided for @itsNameAndWhatItCosts.
  ///
  /// In en, this message translates to:
  /// **'Its name and what it costs per minute of use.'**
  String get itsNameAndWhatItCosts;

  /// No description provided for @create2.
  ///
  /// In en, this message translates to:
  /// **'Create {noun}'**
  String create2(Object noun);

  /// No description provided for @researchAnalyst.
  ///
  /// In en, this message translates to:
  /// **'Research analyst'**
  String get researchAnalyst;

  /// No description provided for @giveItAName.
  ///
  /// In en, this message translates to:
  /// **'Give it a name'**
  String get giveItAName;

  /// No description provided for @shortDescription.
  ///
  /// In en, this message translates to:
  /// **'Short description'**
  String get shortDescription;

  /// No description provided for @whatPeopleHireItFor.
  ///
  /// In en, this message translates to:
  /// **'What people hire it for'**
  String get whatPeopleHireItFor;

  /// No description provided for @instructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get instructions;

  /// No description provided for @youAreACarefulResearchAnalyst.
  ///
  /// In en, this message translates to:
  /// **'You are a careful research analyst. Cite every source…'**
  String get youAreACarefulResearchAnalyst;

  /// No description provided for @charactersItsSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count} characters · its system prompt'**
  String charactersItsSystemPrompt(Object count);

  /// No description provided for @noLlmProviderIsEnabledYet.
  ///
  /// In en, this message translates to:
  /// **'No LLM provider is enabled yet. Add one under AI › Providers, then pick the model here.'**
  String get noLlmProviderIsEnabledYet;

  /// No description provided for @pickAProviderFirstOrKeep.
  ///
  /// In en, this message translates to:
  /// **'Pick a provider first, or keep the platform default.'**
  String get pickAProviderFirstOrKeep;

  /// No description provided for @platformDefault.
  ///
  /// In en, this message translates to:
  /// **'Platform default'**
  String get platformDefault;

  /// No description provided for @pricePerMinute.
  ///
  /// In en, this message translates to:
  /// **'Price per minute'**
  String get pricePerMinute;

  /// No description provided for @usesThePlatformSRateFrom.
  ///
  /// In en, this message translates to:
  /// **'Uses the platform’s {value} rate from Settings › Pricing.'**
  String usesThePlatformSRateFrom(Object value);

  /// No description provided for @creditsAMinuteOnTopOf.
  ///
  /// In en, this message translates to:
  /// **'{compactDecimal} credits a minute, on top of model tokens.'**
  String creditsAMinuteOnTopOf(Object compactDecimal);

  /// No description provided for @platformRate.
  ///
  /// In en, this message translates to:
  /// **'Platform rate'**
  String get platformRate;

  /// No description provided for @min2.
  ///
  /// In en, this message translates to:
  /// **'\${compactDecimal} / min'**
  String min2(Object compactDecimal);

  /// No description provided for @listInTheMarket.
  ///
  /// In en, this message translates to:
  /// **'List in the market'**
  String get listInTheMarket;

  /// No description provided for @howThisAppearsToPeopleBrowsing.
  ///
  /// In en, this message translates to:
  /// **'How this {type} appears to people browsing, and what it costs to add.'**
  String howThisAppearsToPeopleBrowsing(Object type);

  /// No description provided for @listingTitle.
  ///
  /// In en, this message translates to:
  /// **'Listing title'**
  String get listingTitle;

  /// No description provided for @whatItDoesAndWhoIt.
  ///
  /// In en, this message translates to:
  /// **'What it does and who it is for'**
  String get whatItDoesAndWhoIt;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @freeToAddUsageIsStill.
  ///
  /// In en, this message translates to:
  /// **'Free to add; usage is still billed per minute.'**
  String get freeToAddUsageIsStill;

  /// No description provided for @paidOnceWhenAdded.
  ///
  /// In en, this message translates to:
  /// **'≈ {formatLedgerUsd}, paid once when added.'**
  String paidOnceWhenAdded(Object formatLedgerUsd);

  /// No description provided for @descriptionIsUnclear.
  ///
  /// In en, this message translates to:
  /// **'Description is unclear'**
  String get descriptionIsUnclear;

  /// No description provided for @theOwnerSeesWhyAndCan.
  ///
  /// In en, this message translates to:
  /// **'The owner sees why and can fix it and submit again.'**
  String get theOwnerSeesWhyAndCan;

  /// No description provided for @unclearDescription.
  ///
  /// In en, this message translates to:
  /// **'Unclear description'**
  String get unclearDescription;

  /// No description provided for @doesNotWork.
  ///
  /// In en, this message translates to:
  /// **'Does not work'**
  String get doesNotWork;

  /// No description provided for @priceTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Price too high'**
  String get priceTooHigh;

  /// No description provided for @policyViolation.
  ///
  /// In en, this message translates to:
  /// **'Policy violation'**
  String get policyViolation;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @adviceForTheOwnerOptional.
  ///
  /// In en, this message translates to:
  /// **'Advice for the owner (optional)'**
  String get adviceForTheOwnerOptional;

  /// No description provided for @edit5.
  ///
  /// In en, this message translates to:
  /// **'Edit {text}'**
  String edit5(Object text);

  /// No description provided for @anAppServedByAnMcp.
  ///
  /// In en, this message translates to:
  /// **'An app served by an MCP server. With shared credentials the node checks that it answers before saving.'**
  String get anAppServedByAnMcp;

  /// No description provided for @addApp.
  ///
  /// In en, this message translates to:
  /// **'Add app'**
  String get addApp;

  /// No description provided for @marketData.
  ///
  /// In en, this message translates to:
  /// **'Market data'**
  String get marketData;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// No description provided for @enterTheFullHttpSAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter the full http(s) address'**
  String get enterTheFullHttpSAddress;

  /// No description provided for @sharedKey.
  ///
  /// In en, this message translates to:
  /// **'Shared key'**
  String get sharedKey;

  /// No description provided for @everyoneUsesTheCredentialsYouEnter.
  ///
  /// In en, this message translates to:
  /// **'Everyone uses the credentials you enter here.'**
  String get everyoneUsesTheCredentialsYouEnter;

  /// No description provided for @eachPerson.
  ///
  /// In en, this message translates to:
  /// **'Each person'**
  String get eachPerson;

  /// No description provided for @peopleConnectTheirOwnAccountThe.
  ///
  /// In en, this message translates to:
  /// **'People connect their own account the first time they use it.'**
  String get peopleConnectTheirOwnAccountThe;

  /// No description provided for @newAccessToken.
  ///
  /// In en, this message translates to:
  /// **'New access token'**
  String get newAccessToken;

  /// No description provided for @accessToken.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get accessToken;

  /// No description provided for @leaveEmptyToKeepTheCurrent.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the current one.'**
  String get leaveEmptyToKeepTheCurrent;

  /// No description provided for @sentAsABearerTokenOptional.
  ///
  /// In en, this message translates to:
  /// **'Sent as a bearer token. Optional for open servers.'**
  String get sentAsABearerTokenOptional;

  /// No description provided for @extraHeaders.
  ///
  /// In en, this message translates to:
  /// **'Extra headers'**
  String get extraHeaders;

  /// No description provided for @forServersThatExpectTheirOwn.
  ///
  /// In en, this message translates to:
  /// **'For servers that expect their own key header.'**
  String get forServersThatExpectTheirOwn;

  /// No description provided for @header.
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get header;

  /// No description provided for @listInTheCatalog.
  ///
  /// In en, this message translates to:
  /// **'List in the catalog'**
  String get listInTheCatalog;

  /// No description provided for @everyProjectOnThisNodeCan.
  ///
  /// In en, this message translates to:
  /// **'Every project on this node can add it.'**
  String get everyProjectOnThisNodeCan;

  /// No description provided for @operate.
  ///
  /// In en, this message translates to:
  /// **'Operate'**
  String get operate;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @whatNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'What needs attention'**
  String get whatNeedsAttention;

  /// No description provided for @accountsWalletsAndRoles.
  ///
  /// In en, this message translates to:
  /// **'Accounts, wallets and roles'**
  String get accountsWalletsAndRoles;

  /// No description provided for @workspacesMachinesAndSpend.
  ///
  /// In en, this message translates to:
  /// **'Workspaces, machines and spend'**
  String get workspacesMachinesAndSpend;

  /// No description provided for @chatReports.
  ///
  /// In en, this message translates to:
  /// **'Chat reports'**
  String get chatReports;

  /// No description provided for @messagesAndChatsPeopleReported.
  ///
  /// In en, this message translates to:
  /// **'Messages and chats people reported'**
  String get messagesAndChatsPeopleReported;

  /// No description provided for @postReports.
  ///
  /// In en, this message translates to:
  /// **'Post reports'**
  String get postReports;

  /// No description provided for @feedPostsPeopleReported.
  ///
  /// In en, this message translates to:
  /// **'Feed posts people reported'**
  String get feedPostsPeopleReported;

  /// No description provided for @catalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalog;

  /// No description provided for @createPriceAndApproveAgents.
  ///
  /// In en, this message translates to:
  /// **'Create, price and approve agents'**
  String get createPriceAndApproveAgents;

  /// No description provided for @appsMcpServersAndWhatThey.
  ///
  /// In en, this message translates to:
  /// **'Apps, MCP servers and what they cost'**
  String get appsMcpServersAndWhatThey;

  /// No description provided for @connectorApps.
  ///
  /// In en, this message translates to:
  /// **'Connector apps'**
  String get connectorApps;

  /// No description provided for @googleComposioAndArcadeInThe.
  ///
  /// In en, this message translates to:
  /// **'Google, Composio and Arcade, in the Apps catalog'**
  String get googleComposioAndArcadeInThe;

  /// No description provided for @talent.
  ///
  /// In en, this message translates to:
  /// **'Talent'**
  String get talent;

  /// No description provided for @peopleListedForHire.
  ///
  /// In en, this message translates to:
  /// **'People listed for hire'**
  String get peopleListedForHire;

  /// No description provided for @talentRequests.
  ///
  /// In en, this message translates to:
  /// **'Talent requests'**
  String get talentRequests;

  /// No description provided for @jobsPeoplePostAndPartnerKeys.
  ///
  /// In en, this message translates to:
  /// **'Jobs people post and partner keys'**
  String get jobsPeoplePostAndPartnerKeys;

  /// No description provided for @money.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get money;

  /// No description provided for @financeOverview.
  ///
  /// In en, this message translates to:
  /// **'Finance · Overview'**
  String get financeOverview;

  /// No description provided for @revenueCostsAndReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Revenue, costs and reconciliation'**
  String get revenueCostsAndReconciliation;

  /// No description provided for @financePurchases.
  ///
  /// In en, this message translates to:
  /// **'Finance · Purchases'**
  String get financePurchases;

  /// No description provided for @storeTransactionsAndEnvironments.
  ///
  /// In en, this message translates to:
  /// **'Store transactions and environments'**
  String get storeTransactionsAndEnvironments;

  /// No description provided for @financePayouts.
  ///
  /// In en, this message translates to:
  /// **'Finance · Payouts'**
  String get financePayouts;

  /// No description provided for @reviewAndResolvePayoutRequests.
  ///
  /// In en, this message translates to:
  /// **'Review and resolve payout requests'**
  String get reviewAndResolvePayoutRequests;

  /// No description provided for @organizationsPlatformsAndRequests.
  ///
  /// In en, this message translates to:
  /// **'Organizations, platforms and requests'**
  String get organizationsPlatformsAndRequests;

  /// No description provided for @endpointsAndApiKeys.
  ///
  /// In en, this message translates to:
  /// **'Endpoints and API keys'**
  String get endpointsAndApiKeys;

  /// No description provided for @modelListAndTokenPrices.
  ///
  /// In en, this message translates to:
  /// **'Model list and token prices'**
  String get modelListAndTokenPrices;

  /// No description provided for @decisionModel.
  ///
  /// In en, this message translates to:
  /// **'Decision model'**
  String get decisionModel;

  /// No description provided for @appSelectionAndWorkDecisions.
  ///
  /// In en, this message translates to:
  /// **'App selection and work decisions'**
  String get appSelectionAndWorkDecisions;

  /// No description provided for @whatAgentsMakeImagesWith.
  ///
  /// In en, this message translates to:
  /// **'What agents make images with'**
  String get whatAgentsMakeImagesWith;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @speechAndTranscriptionForTalk.
  ///
  /// In en, this message translates to:
  /// **'Speech and transcription for Talk'**
  String get speechAndTranscriptionForTalk;

  /// No description provided for @memoryModels.
  ///
  /// In en, this message translates to:
  /// **'Memory models'**
  String get memoryModels;

  /// No description provided for @learningAndSemanticRecall.
  ///
  /// In en, this message translates to:
  /// **'Learning and semantic recall'**
  String get learningAndSemanticRecall;

  /// No description provided for @aiLog.
  ///
  /// In en, this message translates to:
  /// **'AI log'**
  String get aiLog;

  /// No description provided for @whatPeopleAskedTheirDecillionAssistant.
  ///
  /// In en, this message translates to:
  /// **'What people asked their Decillion assistant'**
  String get whatPeopleAskedTheirDecillionAssistant;

  /// No description provided for @siteEmailsAndWording.
  ///
  /// In en, this message translates to:
  /// **'Site emails and wording'**
  String get siteEmailsAndWording;

  /// No description provided for @governance.
  ///
  /// In en, this message translates to:
  /// **'Governance'**
  String get governance;

  /// No description provided for @policy.
  ///
  /// In en, this message translates to:
  /// **'Policy'**
  String get policy;

  /// No description provided for @whatAgentsMayDoAskAbout.
  ///
  /// In en, this message translates to:
  /// **'What agents may do, ask about or never do'**
  String get whatAgentsMayDoAskAbout;

  /// No description provided for @audit.
  ///
  /// In en, this message translates to:
  /// **'Audit'**
  String get audit;

  /// No description provided for @everyAgentActionWhoStartedIt.
  ///
  /// In en, this message translates to:
  /// **'Every agent action, who started it and why'**
  String get everyAgentActionWhoStartedIt;

  /// No description provided for @agentsOnPeopleSOwnComputers.
  ///
  /// In en, this message translates to:
  /// **'Agents on people\'\'s own computers (off by default)'**
  String get agentsOnPeopleSOwnComputers;

  /// No description provided for @channels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channels;

  /// No description provided for @slackTeamsSms.
  ///
  /// In en, this message translates to:
  /// **'Slack, Teams, SMS'**
  String get slackTeamsSms;

  /// No description provided for @wherePeopleReachTheirAgents.
  ///
  /// In en, this message translates to:
  /// **'Where people reach their agents'**
  String get wherePeopleReachTheirAgents;

  /// No description provided for @enterprise.
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get enterprise;

  /// No description provided for @openidConnectProviders.
  ///
  /// In en, this message translates to:
  /// **'OpenID Connect providers'**
  String get openidConnectProviders;

  /// No description provided for @directory.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get directory;

  /// No description provided for @scimOrganizationsAndWorkloadIdentity.
  ///
  /// In en, this message translates to:
  /// **'SCIM, organizations and workload identity'**
  String get scimOrganizationsAndWorkloadIdentity;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @deploymentChecklist.
  ///
  /// In en, this message translates to:
  /// **'Deployment checklist'**
  String get deploymentChecklist;

  /// No description provided for @hostMeshAndLiveTelemetry.
  ///
  /// In en, this message translates to:
  /// **'Host, mesh and live telemetry'**
  String get hostMeshAndLiveTelemetry;

  /// No description provided for @nodeModules.
  ///
  /// In en, this message translates to:
  /// **'Node · Modules'**
  String get nodeModules;

  /// No description provided for @runtimeModulesAndActiveAdapters.
  ///
  /// In en, this message translates to:
  /// **'Runtime modules and active adapters'**
  String get runtimeModulesAndActiveAdapters;

  /// No description provided for @nodeLogs.
  ///
  /// In en, this message translates to:
  /// **'Node · Logs'**
  String get nodeLogs;

  /// No description provided for @serverEventStream.
  ///
  /// In en, this message translates to:
  /// **'Server event stream'**
  String get serverEventStream;

  /// No description provided for @sandboxes.
  ///
  /// In en, this message translates to:
  /// **'Sandboxes'**
  String get sandboxes;

  /// No description provided for @machinesRunningAtTheProvider.
  ///
  /// In en, this message translates to:
  /// **'Machines running at the provider'**
  String get machinesRunningAtTheProvider;

  /// No description provided for @volumesAndProjectFiles.
  ///
  /// In en, this message translates to:
  /// **'Volumes and project files'**
  String get volumesAndProjectFiles;

  /// No description provided for @settingsPricing.
  ///
  /// In en, this message translates to:
  /// **'Settings · Pricing'**
  String get settingsPricing;

  /// No description provided for @runtimeAndResourceRates.
  ///
  /// In en, this message translates to:
  /// **'Runtime and resource rates'**
  String get runtimeAndResourceRates;

  /// No description provided for @settingsMachine.
  ///
  /// In en, this message translates to:
  /// **'Settings · Machine'**
  String get settingsMachine;

  /// No description provided for @computerSizeReserveAndCeiling.
  ///
  /// In en, this message translates to:
  /// **'Computer size, reserve and ceiling'**
  String get computerSizeReserveAndCeiling;

  /// No description provided for @settingsAgenticEngine.
  ///
  /// In en, this message translates to:
  /// **'Settings · Agentic engine'**
  String get settingsAgenticEngine;

  /// No description provided for @whatEveryAgentOnThisNode2.
  ///
  /// In en, this message translates to:
  /// **'What every agent on this node runs on'**
  String get whatEveryAgentOnThisNode2;

  /// No description provided for @settingsAgentInstructions.
  ///
  /// In en, this message translates to:
  /// **'Settings · Agent instructions'**
  String get settingsAgentInstructions;

  /// No description provided for @universalSystemInstructions.
  ///
  /// In en, this message translates to:
  /// **'Universal system instructions'**
  String get universalSystemInstructions;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Settings · Categories'**
  String get settingsCategories;

  /// No description provided for @marketplaceCategories.
  ///
  /// In en, this message translates to:
  /// **'Marketplace categories'**
  String get marketplaceCategories;

  /// No description provided for @closeAdminConsole.
  ///
  /// In en, this message translates to:
  /// **'Close admin console'**
  String get closeAdminConsole;

  /// No description provided for @agentCapability.
  ///
  /// In en, this message translates to:
  /// **'Agent capability: {c}'**
  String agentCapability(Object c);

  /// No description provided for @changesApplyToItsNextConversation.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to its next conversation; its computer is recreated with them.'**
  String get changesApplyToItsNextConversation;

  /// No description provided for @anAssistantThatWorksInYour.
  ///
  /// In en, this message translates to:
  /// **'An assistant that works in your rooms with its own model and instructions.'**
  String get anAssistantThatWorksInYour;

  /// No description provided for @pleaseCompleteTheRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Please complete the required fields.'**
  String get pleaseCompleteTheRequiredFields;

  /// No description provided for @eGNovaHelper.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nova Helper'**
  String get eGNovaHelper;

  /// No description provided for @whatDoesItDo.
  ///
  /// In en, this message translates to:
  /// **'What does it do?'**
  String get whatDoesItDo;

  /// No description provided for @describeTheAgentSRoleGoals.
  ///
  /// In en, this message translates to:
  /// **'Describe the agent’s role, goals and constraints…'**
  String get describeTheAgentSRoleGoals;

  /// No description provided for @stepsPerTask.
  ///
  /// In en, this message translates to:
  /// **'Steps per task'**
  String get stepsPerTask;

  /// No description provided for @howManyToolCallsAndReplies.
  ///
  /// In en, this message translates to:
  /// **'How many tool calls and replies it may take before stopping.'**
  String get howManyToolCallsAndReplies;

  /// No description provided for @replyLength.
  ///
  /// In en, this message translates to:
  /// **'Reply length'**
  String get replyLength;

  /// No description provided for @theMostTokensOneReplyMay.
  ///
  /// In en, this message translates to:
  /// **'The most tokens one reply may use.'**
  String get theMostTokensOneReplyMay;

  /// No description provided for @short1k.
  ///
  /// In en, this message translates to:
  /// **'Short · 1K'**
  String get short1k;

  /// No description provided for @normal2k.
  ///
  /// In en, this message translates to:
  /// **'Normal · 2K'**
  String get normal2k;

  /// No description provided for @long4k.
  ///
  /// In en, this message translates to:
  /// **'Long · 4K'**
  String get long4k;

  /// No description provided for @veryLong8k.
  ///
  /// In en, this message translates to:
  /// **'Very long · 8K'**
  String get veryLong8k;

  /// No description provided for @custom2.
  ///
  /// In en, this message translates to:
  /// **'Custom · {maxTokens}'**
  String custom2(Object maxTokens);

  /// No description provided for @capabilities.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get capabilities;

  /// No description provided for @couldNotLoadLlmModels.
  ///
  /// In en, this message translates to:
  /// **'Could not load LLM models: {catalogError}'**
  String couldNotLoadLlmModels(Object catalogError);

  /// No description provided for @noLlmProviderIsConfiguredOn.
  ///
  /// In en, this message translates to:
  /// **'No LLM provider is configured on this node yet. The node admin must add one in Admin console → LLM.'**
  String get noLlmProviderIsConfiguredOn;

  /// No description provided for @inputOutputPer1mTokens.
  ///
  /// In en, this message translates to:
  /// **'{formatLedgerUsdPerMillion} input · {formatLedgerUsdPerMillion2} output per 1M tokens'**
  String inputOutputPer1mTokens(
    Object formatLedgerUsdPerMillion,
    Object formatLedgerUsdPerMillion2,
  );

  /// No description provided for @computerSize.
  ///
  /// In en, this message translates to:
  /// **'Computer size'**
  String get computerSize;

  /// No description provided for @whatItsMachineIsCreatedWith.
  ///
  /// In en, this message translates to:
  /// **'What its machine is created with; bigger costs more per minute.'**
  String get whatItsMachineIsCreatedWith;

  /// No description provided for @couldNotLoad2.
  ///
  /// In en, this message translates to:
  /// **'Could not load: {e}'**
  String couldNotLoad2(Object e);

  /// No description provided for @onlyTheAppSOwnerCan.
  ///
  /// In en, this message translates to:
  /// **'Only the app’s owner can edit it.'**
  String get onlyTheAppSOwnerCan;

  /// No description provided for @openTheAppFromAWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open the app from a workspace it was added to.'**
  String get openTheAppFromAWorkspace;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open: {e}'**
  String couldNotOpen(Object e);

  /// No description provided for @anAssistantWithItsOwnModel.
  ///
  /// In en, this message translates to:
  /// **'An assistant with its own model'**
  String get anAssistantWithItsOwnModel;

  /// No description provided for @app.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get app;

  /// No description provided for @aBackendAndTheFrontendIt.
  ///
  /// In en, this message translates to:
  /// **'A backend and the frontend it is used through'**
  String get aBackendAndTheFrontendIt;

  /// No description provided for @yourAgentsAndAppsCreateRun.
  ///
  /// In en, this message translates to:
  /// **'Your agents and apps — create, run, refine'**
  String get yourAgentsAndAppsCreateRun;

  /// No description provided for @noAgentsYet2.
  ///
  /// In en, this message translates to:
  /// **'No agents yet'**
  String get noAgentsYet2;

  /// No description provided for @spinUpAnAssistantWithIts.
  ///
  /// In en, this message translates to:
  /// **'Spin up an assistant with its own model and skills.'**
  String get spinUpAnAssistantWithIts;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get running;

  /// No description provided for @noAppsYet.
  ///
  /// In en, this message translates to:
  /// **'No apps yet'**
  String get noAppsYet;

  /// No description provided for @buildABackendAndTheFrontend.
  ///
  /// In en, this message translates to:
  /// **'Build a backend and the frontend people use it through.'**
  String get buildABackendAndTheFrontend;

  /// No description provided for @managed.
  ///
  /// In en, this message translates to:
  /// **'Managed'**
  String get managed;

  /// No description provided for @installed.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get installed;

  /// No description provided for @stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stopped;

  /// No description provided for @agentPicture.
  ///
  /// In en, this message translates to:
  /// **'agent picture'**
  String get agentPicture;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @appPicture.
  ///
  /// In en, this message translates to:
  /// **'app picture'**
  String get appPicture;

  /// No description provided for @itsNameAndWhatPeopleAnd.
  ///
  /// In en, this message translates to:
  /// **'Its name and what people and agents read about it.'**
  String get itsNameAndWhatPeopleAnd;

  /// No description provided for @nameTheApp.
  ///
  /// In en, this message translates to:
  /// **'Name the app.'**
  String get nameTheApp;

  /// No description provided for @askAnything.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} anything.'**
  String askAnything(Object name);

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message...'**
  String get message;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @workspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspace;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @couldNotWakeUp.
  ///
  /// In en, this message translates to:
  /// **'Could not wake up: {wakeError}'**
  String couldNotWakeUp(Object wakeError);

  /// No description provided for @wakingUpThisTakesAMoment.
  ///
  /// In en, this message translates to:
  /// **'Waking up… this takes a moment the first time.'**
  String get wakingUpThisTakesAMoment;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @thisPlatformCouldNotBeReached.
  ///
  /// In en, this message translates to:
  /// **'This platform could not be reached'**
  String get thisPlatformCouldNotBeReached;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @singleSignOnFailed.
  ///
  /// In en, this message translates to:
  /// **'Single sign-on failed: {e}'**
  String singleSignOnFailed(Object e);

  /// No description provided for @continueWithSingleSignOn.
  ///
  /// In en, this message translates to:
  /// **'Continue with single sign-on'**
  String get continueWithSingleSignOn;

  /// No description provided for @workEmail.
  ///
  /// In en, this message translates to:
  /// **'Work email'**
  String get workEmail;

  /// No description provided for @enterYourInviteCodeToCreate.
  ///
  /// In en, this message translates to:
  /// **'Enter your invite code to create an account.'**
  String get enterYourInviteCodeToCreate;

  /// No description provided for @authenticationFailed.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed'**
  String get authenticationFailed;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get signInFailed;

  /// No description provided for @googleSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed: {error}'**
  String googleSignInFailed(Object error);

  /// No description provided for @appleSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Apple sign-in failed: {error}'**
  String appleSignInFailed(Object error);

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @verificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get verificationCode;

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get code;

  /// No description provided for @chooseANewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get chooseANewPassword;

  /// No description provided for @passwordUpdatedYouCanSignIn.
  ///
  /// In en, this message translates to:
  /// **'Password updated. You can sign in now.'**
  String get passwordUpdatedYouCanSignIn;

  /// No description provided for @passwordResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Password reset failed: {error}'**
  String passwordResetFailed(Object error);

  /// No description provided for @verifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get verifyEmail;

  /// No description provided for @n6DigitCodeAskTheNode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code (ask the node\'\'s administrator)'**
  String get n6DigitCodeAskTheNode;

  /// No description provided for @n6DigitCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'6-digit code sent to {email}'**
  String n6DigitCodeSentTo(Object email);

  /// No description provided for @emailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get emailVerified;

  /// No description provided for @verificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification failed: {error}'**
  String verificationFailed(Object error);

  /// No description provided for @signInOrCreateYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create your account'**
  String get signInOrCreateYourAccount;

  /// No description provided for @yourFederatedAgenticWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Your federated agentic workspace'**
  String get yourFederatedAgenticWorkspace;

  /// No description provided for @handleOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Handle or email'**
  String get handleOrEmail;

  /// No description provided for @handle.
  ///
  /// In en, this message translates to:
  /// **'Handle'**
  String get handle;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCode;

  /// No description provided for @thisNodeTakesNewPeopleBy.
  ///
  /// In en, this message translates to:
  /// **'This node takes new people by invitation'**
  String get thisNodeTakesNewPeopleBy;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @continueWith.
  ///
  /// In en, this message translates to:
  /// **'Continue with {first}'**
  String continueWith(Object first);

  /// No description provided for @chats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chats;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @couldNotOpenThisArea.
  ///
  /// In en, this message translates to:
  /// **'Could not open this area: {error}'**
  String couldNotOpenThisArea(Object error);

  /// No description provided for @minimise.
  ///
  /// In en, this message translates to:
  /// **'Minimise'**
  String get minimise;

  /// No description provided for @reopenFromGadgets.
  ///
  /// In en, this message translates to:
  /// **'Reopen from Gadgets'**
  String get reopenFromGadgets;

  /// No description provided for @openAsPage.
  ///
  /// In en, this message translates to:
  /// **'Open as page'**
  String get openAsPage;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move {name}'**
  String move(Object name);

  /// No description provided for @thisGadgetHasNoAppUi.
  ///
  /// In en, this message translates to:
  /// **'This gadget has no App UI preview.'**
  String get thisGadgetHasNoAppUi;

  /// No description provided for @gadgets.
  ///
  /// In en, this message translates to:
  /// **'Gadgets'**
  String get gadgets;

  /// No description provided for @manageGadgets.
  ///
  /// In en, this message translates to:
  /// **'Manage gadgets'**
  String get manageGadgets;

  /// No description provided for @couldNotRemove.
  ///
  /// In en, this message translates to:
  /// **'Could not remove {name}: {e}'**
  String couldNotRemove(Object name, Object e);

  /// No description provided for @couldNotLoadYourGadgets.
  ///
  /// In en, this message translates to:
  /// **'Could not load your gadgets'**
  String get couldNotLoadYourGadgets;

  /// No description provided for @noGadgetsYet.
  ///
  /// In en, this message translates to:
  /// **'No gadgets yet'**
  String get noGadgetsYet;

  /// No description provided for @askYourDecillionAssistantOrAn.
  ///
  /// In en, this message translates to:
  /// **'Ask your Decillion assistant, or an agent in a workspace, to make you one — a tracker, a board, a dashboard. It shows up here, ready to float on screen or tuck away.'**
  String get askYourDecillionAssistantOrAn;

  /// No description provided for @nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing {toLowerCase}'**
  String nothing(Object toLowerCase);

  /// No description provided for @tryAnotherFilterToSeeThe.
  ///
  /// In en, this message translates to:
  /// **'Try another filter to see the rest of your gadgets.'**
  String get tryAnotherFilterToSeeThe;

  /// No description provided for @universal.
  ///
  /// In en, this message translates to:
  /// **'Universal'**
  String get universal;

  /// No description provided for @yourAccountEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Your account · everywhere'**
  String get yourAccountEverywhere;

  /// No description provided for @thisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'This workspace'**
  String get thisWorkspace;

  /// No description provided for @sharedWithItsMembers.
  ///
  /// In en, this message translates to:
  /// **'Shared with its members'**
  String get sharedWithItsMembers;

  /// No description provided for @madeForYouInCreatorMode.
  ///
  /// In en, this message translates to:
  /// **'Made for you in Creator mode'**
  String get madeForYouInCreatorMode;

  /// No description provided for @onScreenMinimised.
  ///
  /// In en, this message translates to:
  /// **'{open} on screen · {docked} minimised'**
  String onScreenMinimised(Object open, Object docked);

  /// No description provided for @minimiseAll.
  ///
  /// In en, this message translates to:
  /// **'Minimise all'**
  String get minimiseAll;

  /// No description provided for @onScreen.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get onScreen;

  /// No description provided for @minimised.
  ///
  /// In en, this message translates to:
  /// **'Minimised'**
  String get minimised;

  /// No description provided for @ownPage.
  ///
  /// In en, this message translates to:
  /// **'Own page'**
  String get ownPage;

  /// No description provided for @floatsOnWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Floats on workspace'**
  String get floatsOnWorkspace;

  /// No description provided for @untitledGadget.
  ///
  /// In en, this message translates to:
  /// **'Untitled gadget'**
  String get untitledGadget;

  /// No description provided for @web.
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get web;

  /// No description provided for @allowMicrophoneAccessToRecordA.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to record a voice message.'**
  String get allowMicrophoneAccessToRecordA;

  /// No description provided for @nothingWasRecorded.
  ///
  /// In en, this message translates to:
  /// **'Nothing was recorded.'**
  String get nothingWasRecorded;

  /// No description provided for @discardVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Discard voice message'**
  String get discardVoiceMessage;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @stopAndListenBeforeSending.
  ///
  /// In en, this message translates to:
  /// **'Stop and listen before sending'**
  String get stopAndListenBeforeSending;

  /// No description provided for @sendVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Send voice message'**
  String get sendVoiceMessage;

  /// No description provided for @allowMicrophoneAccessToTalk.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to talk.'**
  String get allowMicrophoneAccessToTalk;

  /// No description provided for @noSpeechCameBack.
  ///
  /// In en, this message translates to:
  /// **'No speech came back.'**
  String get noSpeechCameBack;

  /// No description provided for @gettingReady.
  ///
  /// In en, this message translates to:
  /// **'Getting ready…'**
  String get gettingReady;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get listening;

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get thinking;

  /// No description provided for @tapToInterrupt.
  ///
  /// In en, this message translates to:
  /// **'Tap to interrupt'**
  String get tapToInterrupt;

  /// No description provided for @tapToTalk.
  ///
  /// In en, this message translates to:
  /// **'Tap to talk'**
  String get tapToTalk;

  /// No description provided for @couldnTListen.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t listen'**
  String get couldnTListen;

  /// No description provided for @noted.
  ///
  /// In en, this message translates to:
  /// **'Noted.'**
  String get noted;

  /// No description provided for @voiceIsNotSetUpOn.
  ///
  /// In en, this message translates to:
  /// **'Voice is not set up on this node. Ask an admin to enable speech and transcription under Admin → AI → Voice.'**
  String get voiceIsNotSetUpOn;

  /// No description provided for @couldnTPlayTheSpokenAnswer.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play the spoken answer. Its text is on screen.'**
  String get couldnTPlayTheSpokenAnswer;

  /// No description provided for @couldnTThatTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t {value} that. Try again.'**
  String couldnTThatTryAgain(Object value);

  /// No description provided for @couldnTStartListening.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start listening.'**
  String get couldnTStartListening;

  /// No description provided for @tapConfirmOnTheScreenTo.
  ///
  /// In en, this message translates to:
  /// **'Tap Confirm on the screen to go ahead.'**
  String get tapConfirmOnTheScreenTo;

  /// No description provided for @couldnTSendThatTapTo.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send that. Tap to try again.'**
  String get couldnTSendThatTapTo;

  /// No description provided for @noAnswerCameTapToTry.
  ///
  /// In en, this message translates to:
  /// **'No answer came. Tap to try again.'**
  String get noAnswerCameTapToTry;

  /// No description provided for @balanceCapsAndHowToCall.
  ///
  /// In en, this message translates to:
  /// **'Balance, caps and how to call the API'**
  String get balanceCapsAndHowToCall;

  /// No description provided for @apiKeys.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get apiKeys;

  /// No description provided for @secretsThatCallTheDeveloperHost.
  ///
  /// In en, this message translates to:
  /// **'Secrets that call the developer host'**
  String get secretsThatCallTheDeveloperHost;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @peopleInThisOrganization.
  ///
  /// In en, this message translates to:
  /// **'People in this organization'**
  String get peopleInThisOrganization;

  /// No description provided for @metering.
  ///
  /// In en, this message translates to:
  /// **'Metering'**
  String get metering;

  /// No description provided for @spendAndVolumeOverTime.
  ///
  /// In en, this message translates to:
  /// **'Spend and volume over time'**
  String get spendAndVolumeOverTime;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @recentRequestsForThisOrganization.
  ///
  /// In en, this message translates to:
  /// **'Recent requests for this organization'**
  String get recentRequestsForThisOrganization;

  /// No description provided for @modelsThisNodeOffers.
  ///
  /// In en, this message translates to:
  /// **'Models this node offers'**
  String get modelsThisNodeOffers;

  /// No description provided for @playground.
  ///
  /// In en, this message translates to:
  /// **'Playground'**
  String get playground;

  /// No description provided for @tryAModelAgainstThisOrganization.
  ///
  /// In en, this message translates to:
  /// **'Try a model against this organization'**
  String get tryAModelAgainstThisOrganization;

  /// No description provided for @compute.
  ///
  /// In en, this message translates to:
  /// **'Compute'**
  String get compute;

  /// No description provided for @linuxMachinesDrivenThroughTheApi.
  ///
  /// In en, this message translates to:
  /// **'Linux machines driven through the API'**
  String get linuxMachinesDrivenThroughTheApi;

  /// No description provided for @filesUploadedThroughTheApi.
  ///
  /// In en, this message translates to:
  /// **'Files uploaded through the API'**
  String get filesUploadedThroughTheApi;

  /// No description provided for @build.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get build;

  /// No description provided for @yourIsolatedProductEnvironmentsAndTheir.
  ///
  /// In en, this message translates to:
  /// **'Your isolated product environments and their users'**
  String get yourIsolatedProductEnvironmentsAndTheir;

  /// No description provided for @platformApi.
  ///
  /// In en, this message translates to:
  /// **'Platform API'**
  String get platformApi;

  /// No description provided for @everyNonAdminActionForA.
  ///
  /// In en, this message translates to:
  /// **'Every non-admin action for a full Buddy client'**
  String get everyNonAdminActionForA;

  /// No description provided for @workflows.
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get workflows;

  /// No description provided for @installAWholeProductFromOne.
  ///
  /// In en, this message translates to:
  /// **'Install a whole product from one JSON document'**
  String get installAWholeProductFromOne;

  /// No description provided for @newOrganization.
  ///
  /// In en, this message translates to:
  /// **'New organization'**
  String get newOrganization;

  /// No description provided for @acmeLabs.
  ///
  /// In en, this message translates to:
  /// **'Acme Labs'**
  String get acmeLabs;

  /// No description provided for @newOrganization2.
  ///
  /// In en, this message translates to:
  /// **'+ New organization'**
  String get newOrganization2;

  /// No description provided for @invitedYouToAs.
  ///
  /// In en, this message translates to:
  /// **'{invitedBy} invited you to {name} as {role}.'**
  String invitedYouToAs(Object invitedBy, Object name, Object role);

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// No description provided for @couldNotLoad3.
  ///
  /// In en, this message translates to:
  /// **'Could not load: {error}'**
  String couldNotLoad3(Object error);

  /// No description provided for @keysModelsAndThePlatformCollection.
  ///
  /// In en, this message translates to:
  /// **'Keys, models and the platform collection'**
  String get keysModelsAndThePlatformCollection;

  /// No description provided for @buildOnThisNode.
  ///
  /// In en, this message translates to:
  /// **'Build on this node'**
  String get buildOnThisNode;

  /// No description provided for @renamePlatform.
  ///
  /// In en, this message translates to:
  /// **'Rename platform'**
  String get renamePlatform;

  /// No description provided for @newSignUpsToStopAnd.
  ///
  /// In en, this message translates to:
  /// **'New sign-ups to @{slug} stop and its frontend goes away. Accounts, spaces and agents already on it stay.'**
  String newSignUpsToStopAnd(Object slug);

  /// No description provided for @publishAFrontend.
  ///
  /// In en, this message translates to:
  /// **'Publish a frontend'**
  String get publishAFrontend;

  /// No description provided for @noAppsToPublishYetIn.
  ///
  /// In en, this message translates to:
  /// **'No apps to publish yet. In a space you belong to, ask its agents to build your platform\'\'s frontend (an app for the platform\'\'s people, wired to the space\'\'s agents and apps), then come back.'**
  String get noAppsToPublishYetIn;

  /// No description provided for @builtForPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Built for platforms'**
  String get builtForPlatforms;

  /// No description provided for @publish2.
  ///
  /// In en, this message translates to:
  /// **'Publish “{title}”?'**
  String publish2(Object title);

  /// No description provided for @thePlatformSPeopleWillOpen.
  ///
  /// In en, this message translates to:
  /// **'The platform\'\'s people will open it as the platform\'\'s frontend. Its use of the space\'\'s agents and apps runs as you and is billed to you, and reaches only what the app is wired to.'**
  String get thePlatformSPeopleWillOpen;

  /// No description provided for @couldNotOpen2.
  ///
  /// In en, this message translates to:
  /// **'Could not open {base}{url}'**
  String couldNotOpen2(Object base, Object url);

  /// No description provided for @takeTheFrontendDown.
  ///
  /// In en, this message translates to:
  /// **'Take the frontend down?'**
  String get takeTheFrontendDown;

  /// No description provided for @thePlatformSPeopleWillNo.
  ///
  /// In en, this message translates to:
  /// **'The platform\'\'s people will no longer be able to open it.'**
  String get thePlatformSPeopleWillNo;

  /// No description provided for @frontend.
  ///
  /// In en, this message translates to:
  /// **'Frontend'**
  String get frontend;

  /// No description provided for @publishAnAppTheAgentsOf.
  ///
  /// In en, this message translates to:
  /// **'Publish an app the agents of one of your spaces built — Elpian or web, with its own backend — as what this platform\'\'s people open. Its server and page keep using that space\'\'s agents and apps.'**
  String get publishAnAppTheAgentsOf;

  /// No description provided for @publishAnotherApp.
  ///
  /// In en, this message translates to:
  /// **'Publish another app'**
  String get publishAnotherApp;

  /// No description provided for @webApp.
  ///
  /// In en, this message translates to:
  /// **'Web app'**
  String get webApp;

  /// No description provided for @elpianAppRunsNativelyInBuddy.
  ///
  /// In en, this message translates to:
  /// **'Elpian app · runs natively in Buddy clients'**
  String get elpianAppRunsNativelyInBuddy;

  /// No description provided for @copyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get copyAddress;

  /// No description provided for @inTheLoop.
  ///
  /// In en, this message translates to:
  /// **'In the loop'**
  String get inTheLoop;

  /// No description provided for @thisAppUsesNoAgentsOr.
  ///
  /// In en, this message translates to:
  /// **'This app uses no agents or apps of its space.'**
  String get thisAppUsesNoAgentsOr;

  /// No description provided for @peopleOfThisPlatformReachOnly.
  ///
  /// In en, this message translates to:
  /// **'People of this platform reach only these. Their use runs as the person who published the frontend and is billed to them.'**
  String get peopleOfThisPlatformReachOnly;

  /// No description provided for @androidApp.
  ///
  /// In en, this message translates to:
  /// **'Android app'**
  String get androidApp;

  /// No description provided for @buildAgain.
  ///
  /// In en, this message translates to:
  /// **'Build again'**
  String get buildAgain;

  /// No description provided for @aLightweightAppOfThisPlatform.
  ///
  /// In en, this message translates to:
  /// **'A lightweight app of this platform: the Elpian engine and its frontend, nothing else of Buddy. People sign in with their platform accounts, and opening it wakes the platform\'\'s computer wherever they are.'**
  String get aLightweightAppOfThisPlatform;

  /// No description provided for @n3dScenesGodotEngine.
  ///
  /// In en, this message translates to:
  /// **'3D scenes (Godot engine)'**
  String get n3dScenesGodotEngine;

  /// No description provided for @theNextBuildCarriesTheGodot.
  ///
  /// In en, this message translates to:
  /// **'The next build carries the Godot engine: Scene3D runs live. The app is much larger (arm64 only).'**
  String get theNextBuildCarriesTheGodot;

  /// No description provided for @offAScene3dShowsItsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Off: a Scene3D shows its placeholder and the app stays small.'**
  String get offAScene3dShowsItsPlaceholder;

  /// No description provided for @mb.
  ///
  /// In en, this message translates to:
  /// **'{value} MB · {appId}'**
  String mb(Object value, Object appId);

  /// No description provided for @copyDownloadAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy download address'**
  String get copyDownloadAddress;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @building.
  ///
  /// In en, this message translates to:
  /// **'Building {value}: {value2}…'**
  String building(Object value, Object value2);

  /// No description provided for @theLastBuildFailed.
  ///
  /// In en, this message translates to:
  /// **'The last build failed: {value}'**
  String theLastBuildFailed(Object value);

  /// No description provided for @notBuiltYet.
  ///
  /// In en, this message translates to:
  /// **'Not built yet.'**
  String get notBuiltYet;

  /// No description provided for @newPlatform.
  ///
  /// In en, this message translates to:
  /// **'New platform'**
  String get newPlatform;

  /// No description provided for @acme.
  ///
  /// In en, this message translates to:
  /// **'Acme'**
  String get acme;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @urlSlug.
  ///
  /// In en, this message translates to:
  /// **'URL slug'**
  String get urlSlug;

  /// No description provided for @eachPlatformIsAnIsolatedProduct.
  ///
  /// In en, this message translates to:
  /// **'Each platform is an isolated product of this organization, with its own accounts, spaces, agents and frontend.'**
  String get eachPlatformIsAnIsolatedProduct;

  /// No description provided for @noPlatformYet.
  ///
  /// In en, this message translates to:
  /// **'No platform yet'**
  String get noPlatformYet;

  /// No description provided for @createAnIsolatedProductEnvironmentFor.
  ///
  /// In en, this message translates to:
  /// **'Create an isolated product environment for this organization (it can have several). Its users, spaces and agents stay private unless the node admin bridges it to main Buddy. Auth (password, Google, Apple) is the same system — pass the platform slug when signing people up.'**
  String get createAnIsolatedProductEnvironmentFor;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @agentsApps.
  ///
  /// In en, this message translates to:
  /// **'Agents & apps'**
  String get agentsApps;

  /// No description provided for @bridgedToMainBuddyYourUsers.
  ///
  /// In en, this message translates to:
  /// **'Bridged to main Buddy: your users and Buddy users can see each other.'**
  String get bridgedToMainBuddyYourUsers;

  /// No description provided for @isolatedOnlyThisPlatformSAccounts.
  ///
  /// In en, this message translates to:
  /// **'Isolated: only this platform’s accounts see its spaces and agents.'**
  String get isolatedOnlyThisPlatformSAccounts;

  /// No description provided for @authRegisterLoginOauthWithPlatform.
  ///
  /// In en, this message translates to:
  /// **'Auth: register / login / oauth_* with \'{\' \"platform\": \"{slug}\" \'}\''**
  String authRegisterLoginOauthWithPlatform(Object slug);

  /// No description provided for @localUsers.
  ///
  /// In en, this message translates to:
  /// **'Local users'**
  String get localUsers;

  /// No description provided for @noPlatformLocalAccountsYetThey.
  ///
  /// In en, this message translates to:
  /// **'No platform-local accounts yet. They appear when people sign up with this platform slug.'**
  String get noPlatformLocalAccountsYetThey;

  /// No description provided for @platformCollection.
  ///
  /// In en, this message translates to:
  /// **'Platform collection'**
  String get platformCollection;

  /// No description provided for @everyNonAdminProductActionOn.
  ///
  /// In en, this message translates to:
  /// **'Every non-admin product action on this node — the same surface the Buddy client uses — callable with a developer key that has Platform access.'**
  String get everyNonAdminProductActionOn;

  /// No description provided for @actionsAcrossNamespacesNodeAdministrationAdm.
  ///
  /// In en, this message translates to:
  /// **'{count} actions across {count2} namespaces. Node administration (admin.*, admin_*, and the developer console namespace) stays off this door.'**
  String actionsAcrossNamespacesNodeAdministrationAdm(
    Object count,
    Object count2,
  );

  /// No description provided for @searchNamespaceOrAction.
  ///
  /// In en, this message translates to:
  /// **'Search namespace or action'**
  String get searchNamespaceOrAction;

  /// No description provided for @noActionsMatch.
  ///
  /// In en, this message translates to:
  /// **'No actions match.'**
  String get noActionsMatch;

  /// No description provided for @copyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get copyPath;

  /// No description provided for @addFunds.
  ///
  /// In en, this message translates to:
  /// **'Add funds'**
  String get addFunds;

  /// No description provided for @amountInDollars.
  ///
  /// In en, this message translates to:
  /// **'Amount in dollars'**
  String get amountInDollars;

  /// No description provided for @monthlySpendingCap.
  ///
  /// In en, this message translates to:
  /// **'Monthly spending cap'**
  String get monthlySpendingCap;

  /// No description provided for @dollarsAMonth0NoCap.
  ///
  /// In en, this message translates to:
  /// **'Dollars a month (0: no cap)'**
  String get dollarsAMonth0NoCap;

  /// No description provided for @renameOrganization.
  ///
  /// In en, this message translates to:
  /// **'Rename organization'**
  String get renameOrganization;

  /// No description provided for @deleteThisOrganization.
  ///
  /// In en, this message translates to:
  /// **'Delete this organization?'**
  String get deleteThisOrganization;

  /// No description provided for @itsKeysStopWorkingAndIts.
  ///
  /// In en, this message translates to:
  /// **'Its keys stop working and its balance returns to you.'**
  String get itsKeysStopWorkingAndIts;

  /// No description provided for @callingTheApi.
  ///
  /// In en, this message translates to:
  /// **'Calling the API'**
  String get callingTheApi;

  /// No description provided for @copyBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Copy base URL'**
  String get copyBaseUrl;

  /// No description provided for @platformPostV1PlatformNamespaceAction.
  ///
  /// In en, this message translates to:
  /// **'Platform: POST /v1/platform/\'{\'namespace\'}\'/\'{\'action\'}\' with the same key to drive spaces, bots, tools, desk, messenger, finance, themes and the rest of the product (everything except node administration). Grant the key Platform access under API keys.'**
  String get platformPostV1PlatformNamespaceAction;

  /// No description provided for @yourOwnWallet.
  ///
  /// In en, this message translates to:
  /// **'Your own wallet'**
  String get yourOwnWallet;

  /// No description provided for @thisOrganization.
  ///
  /// In en, this message translates to:
  /// **'This organization'**
  String get thisOrganization;

  /// No description provided for @ofACap.
  ///
  /// In en, this message translates to:
  /// **'of a {usd} cap'**
  String ofACap(Object usd);

  /// No description provided for @noCap.
  ///
  /// In en, this message translates to:
  /// **'No cap'**
  String get noCap;

  /// No description provided for @requestsFailed2.
  ///
  /// In en, this message translates to:
  /// **'{count} requests · {count2} failed'**
  String requestsFailed2(Object count, Object count2);

  /// No description provided for @recentMovements.
  ///
  /// In en, this message translates to:
  /// **'Recent movements'**
  String get recentMovements;

  /// No description provided for @deleteOrganization.
  ///
  /// In en, this message translates to:
  /// **'Delete organization'**
  String get deleteOrganization;

  /// No description provided for @platformOf.
  ///
  /// In en, this message translates to:
  /// **'Platform of {name}'**
  String platformOf(Object name);

  /// No description provided for @newKey.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get newKey;

  /// No description provided for @noKeysYetMakeOneTo.
  ///
  /// In en, this message translates to:
  /// **'No keys yet. Make one to call the API.'**
  String get noKeysYetMakeOneTo;

  /// No description provided for @thisMonthRequestsLastUsed.
  ///
  /// In en, this message translates to:
  /// **'{usd} this month · {count} requests · last used {date}'**
  String thisMonthRequestsLastUsed(Object usd, Object count, Object date);

  /// No description provided for @keyOptions.
  ///
  /// In en, this message translates to:
  /// **'Key options'**
  String get keyOptions;

  /// No description provided for @callsWithItStopWorkingAt.
  ///
  /// In en, this message translates to:
  /// **'Calls with it stop working at once.'**
  String get callsWithItStopWorkingAt;

  /// No description provided for @itIsRemovedWithItsHistory.
  ///
  /// In en, this message translates to:
  /// **'It is removed with its history.'**
  String get itIsRemovedWithItsHistory;

  /// No description provided for @platform2.
  ///
  /// In en, this message translates to:
  /// **'Platform…'**
  String get platform2;

  /// No description provided for @copyYourKeyNow.
  ///
  /// In en, this message translates to:
  /// **'Copy your key now'**
  String get copyYourKeyNow;

  /// No description provided for @itIsShownOnlyThisOnce2.
  ///
  /// In en, this message translates to:
  /// **'It is shown only this once.'**
  String get itIsShownOnlyThisOnce2;

  /// No description provided for @modelCalls.
  ///
  /// In en, this message translates to:
  /// **'Model calls'**
  String get modelCalls;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @newApiKey.
  ///
  /// In en, this message translates to:
  /// **'New API key'**
  String get newApiKey;

  /// No description provided for @productionServer.
  ///
  /// In en, this message translates to:
  /// **'Production server'**
  String get productionServer;

  /// No description provided for @monthlyCap2.
  ///
  /// In en, this message translates to:
  /// **'Monthly cap (\$)'**
  String get monthlyCap2;

  /// No description provided for @requestsAMinute.
  ///
  /// In en, this message translates to:
  /// **'Requests a minute'**
  String get requestsAMinute;

  /// No description provided for @createKey.
  ///
  /// In en, this message translates to:
  /// **'Create key'**
  String get createKey;

  /// No description provided for @nothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get nothingYet;

  /// No description provided for @requestsTokens.
  ///
  /// In en, this message translates to:
  /// **'{count} requests · {count2} tokens'**
  String requestsTokens(Object count, Object count2);

  /// No description provided for @lastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String lastDays(Object days);

  /// No description provided for @inOut.
  ///
  /// In en, this message translates to:
  /// **'in / out'**
  String get inOut;

  /// No description provided for @byModel.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get byModel;

  /// No description provided for @byKey.
  ///
  /// In en, this message translates to:
  /// **'By key'**
  String get byKey;

  /// No description provided for @byService.
  ///
  /// In en, this message translates to:
  /// **'By service'**
  String get byService;

  /// No description provided for @searchPathModelOrKey.
  ///
  /// In en, this message translates to:
  /// **'Search path, model or key'**
  String get searchPathModelOrKey;

  /// No description provided for @succeeded.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get succeeded;

  /// No description provided for @ms.
  ///
  /// In en, this message translates to:
  /// **'{date} · {value} · {keyName} · {latencyMs} ms'**
  String ms(Object date, Object value, Object keyName, Object latencyMs);

  /// No description provided for @searchModels.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get searchModels;

  /// No description provided for @copyModelId.
  ///
  /// In en, this message translates to:
  /// **'Copy model id'**
  String get copyModelId;

  /// No description provided for @tryAModel.
  ///
  /// In en, this message translates to:
  /// **'Try a model'**
  String get tryAModel;

  /// No description provided for @noLanguageModelIsOfferedYet.
  ///
  /// In en, this message translates to:
  /// **'No language model is offered yet.'**
  String get noLanguageModelIsOfferedYet;

  /// No description provided for @message2.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message2;

  /// No description provided for @chargedToThisOrganizationLikeAny.
  ///
  /// In en, this message translates to:
  /// **'Charged to this organization like any API call.'**
  String get chargedToThisOrganizationLikeAny;

  /// No description provided for @inOutMs.
  ///
  /// In en, this message translates to:
  /// **'{count} in · {count2} out · {usd} · {latencyMs} ms'**
  String inOutMs(Object count, Object count2, Object usd, Object latencyMs);

  /// No description provided for @runOn.
  ///
  /// In en, this message translates to:
  /// **'Run on {name}'**
  String runOn(Object name);

  /// No description provided for @command.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get command;

  /// No description provided for @lsLaWorkspace.
  ///
  /// In en, this message translates to:
  /// **'ls -la /workspace'**
  String get lsLaWorkspace;

  /// No description provided for @exitMs.
  ///
  /// In en, this message translates to:
  /// **'Exit {exitCode} · {ms} ms'**
  String exitMs(Object exitCode, Object ms);

  /// No description provided for @newComputer.
  ///
  /// In en, this message translates to:
  /// **'New computer'**
  String get newComputer;

  /// No description provided for @linuxMachinesYourCodeDrivesThrough.
  ///
  /// In en, this message translates to:
  /// **'Linux machines your code drives through the API. A running one is billed by the minute and stops after {value} idle minutes.'**
  String linuxMachinesYourCodeDrivesThrough(Object value);

  /// No description provided for @noComputersYet.
  ///
  /// In en, this message translates to:
  /// **'No computers yet.'**
  String get noComputersYet;

  /// No description provided for @vcpuGbMin.
  ///
  /// In en, this message translates to:
  /// **'{status} · {compactDecimal} vCPU · {value} GB · {image} · {compactDecimal2} min'**
  String vcpuGbMin(
    Object status,
    Object compactDecimal,
    Object value,
    Object image,
    Object compactDecimal2,
  );

  /// No description provided for @runACommand.
  ///
  /// In en, this message translates to:
  /// **'Run a command'**
  String get runACommand;

  /// No description provided for @theComputerAndItsFilesAre.
  ///
  /// In en, this message translates to:
  /// **'The computer and its files are removed.'**
  String get theComputerAndItsFilesAre;

  /// No description provided for @gbMemory.
  ///
  /// In en, this message translates to:
  /// **'{value} GB memory'**
  String gbMemory(Object value);

  /// No description provided for @createAndStart.
  ///
  /// In en, this message translates to:
  /// **'Create and start'**
  String get createAndStart;

  /// No description provided for @stored.
  ///
  /// In en, this message translates to:
  /// **'Stored'**
  String get stored;

  /// No description provided for @aMonth.
  ///
  /// In en, this message translates to:
  /// **'A month'**
  String get aMonth;

  /// No description provided for @perGb.
  ///
  /// In en, this message translates to:
  /// **'{usd} per GB'**
  String perGb(Object usd);

  /// No description provided for @largestFile.
  ///
  /// In en, this message translates to:
  /// **'Largest file'**
  String get largestFile;

  /// No description provided for @filesYourCodeUploadsThroughThe.
  ///
  /// In en, this message translates to:
  /// **'Files your code uploads through the API (/v1/files) show up here.'**
  String get filesYourCodeUploadsThroughThe;

  /// No description provided for @deleteFile.
  ///
  /// In en, this message translates to:
  /// **'Delete file'**
  String get deleteFile;

  /// No description provided for @theFileIsRemovedForGood.
  ///
  /// In en, this message translates to:
  /// **'The file is removed for good.'**
  String get theFileIsRemovedForGood;

  /// No description provided for @inviteSomeone.
  ///
  /// In en, this message translates to:
  /// **'Invite someone'**
  String get inviteSomeone;

  /// No description provided for @joinsAs.
  ///
  /// In en, this message translates to:
  /// **'@{value} joins as'**
  String joinsAs(Object value);

  /// No description provided for @yourPersonalOrganization.
  ///
  /// In en, this message translates to:
  /// **'Your personal organization'**
  String get yourPersonalOrganization;

  /// No description provided for @itIsYoursAloneAndUses.
  ///
  /// In en, this message translates to:
  /// **'It is yours alone and uses your own balance. Create an organization from the menu above to work with others and keep a separate balance.'**
  String get itIsYoursAloneAndUses;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get invite;

  /// No description provided for @memberOptions.
  ///
  /// In en, this message translates to:
  /// **'Member options'**
  String get memberOptions;

  /// No description provided for @make.
  ///
  /// In en, this message translates to:
  /// **'Make {r}'**
  String make(Object r);

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @editHistory.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get editHistory;

  /// No description provided for @earlierWordingOfThisMessageNewest.
  ///
  /// In en, this message translates to:
  /// **'Earlier wording of this message, newest change first.'**
  String get earlierWordingOfThisMessageNewest;

  /// No description provided for @couldNotLoadEditHistory.
  ///
  /// In en, this message translates to:
  /// **'Could not load edit history'**
  String get couldNotLoadEditHistory;

  /// No description provided for @current.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlier;

  /// No description provided for @noEarlierWordingIsKeptFor.
  ///
  /// In en, this message translates to:
  /// **'No earlier wording is kept for this message yet.'**
  String get noEarlierWordingIsKeptFor;

  /// No description provided for @playVideo.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get playVideo;

  /// No description provided for @invalidLink.
  ///
  /// In en, this message translates to:
  /// **'Invalid link'**
  String get invalidLink;

  /// No description provided for @deliveredFile.
  ///
  /// In en, this message translates to:
  /// **'Delivered file'**
  String get deliveredFile;

  /// No description provided for @websitePreview.
  ///
  /// In en, this message translates to:
  /// **'Website preview'**
  String get websitePreview;

  /// No description provided for @unsupportedLink.
  ///
  /// In en, this message translates to:
  /// **'Unsupported link'**
  String get unsupportedLink;

  /// No description provided for @couldNotOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Could not open link'**
  String get couldNotOpenLink;

  /// No description provided for @couldNotOpenThisLinkThe.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link. The file or preview may no longer be available.'**
  String get couldNotOpenThisLinkThe;

  /// No description provided for @couldNotOpenPreview.
  ///
  /// In en, this message translates to:
  /// **'Could not open preview'**
  String get couldNotOpenPreview;

  /// No description provided for @newRoom.
  ///
  /// In en, this message translates to:
  /// **'New room'**
  String get newRoom;

  /// No description provided for @roomName.
  ///
  /// In en, this message translates to:
  /// **'Room name'**
  String get roomName;

  /// No description provided for @whatIsItForOptional.
  ///
  /// In en, this message translates to:
  /// **'What is it for? (optional)'**
  String get whatIsItForOptional;

  /// No description provided for @eGLaunchTheSpringSale.
  ///
  /// In en, this message translates to:
  /// **'e.g. Launch the spring sale'**
  String get eGLaunchTheSpringSale;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name}'**
  String downloaded(Object name);

  /// No description provided for @downloaded2.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name} → {saved}'**
  String downloaded2(Object name, Object saved);

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {e}'**
  String downloadFailed(Object e);

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @thisFileIsNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'This file is no longer available.'**
  String get thisFileIsNoLongerAvailable;

  /// No description provided for @forwardedMessage.
  ///
  /// In en, this message translates to:
  /// **'_Forwarded message_'**
  String get forwardedMessage;

  /// No description provided for @forwardedFrom.
  ///
  /// In en, this message translates to:
  /// **'_Forwarded from **{escapeMd}**_'**
  String forwardedFrom(Object escapeMd);

  /// No description provided for @forwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get forwarded;

  /// No description provided for @forwardedToChats.
  ///
  /// In en, this message translates to:
  /// **'Forwarded to {done} chats'**
  String forwardedToChats(Object done);

  /// No description provided for @couldNotForwardTheMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not forward the message'**
  String get couldNotForwardTheMessage;

  /// No description provided for @forwardedToFailed.
  ///
  /// In en, this message translates to:
  /// **'Forwarded to {done}; {failed} failed'**
  String forwardedToFailed(Object done, Object failed);

  /// No description provided for @forwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to…'**
  String get forwardTo;

  /// No description provided for @directChatsAndProjectRoomsYou.
  ///
  /// In en, this message translates to:
  /// **'Direct chats and project rooms you can write in.'**
  String get directChatsAndProjectRoomsYou;

  /// No description provided for @searchChats.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get searchChats;

  /// No description provided for @chatsCouldNotBeLoaded.
  ///
  /// In en, this message translates to:
  /// **'Chats could not be loaded'**
  String get chatsCouldNotBeLoaded;

  /// No description provided for @noOtherChatsToForwardTo.
  ///
  /// In en, this message translates to:
  /// **'No other chats to forward to yet.'**
  String get noOtherChatsToForwardTo;

  /// No description provided for @noChatMatches.
  ///
  /// In en, this message translates to:
  /// **'No chat matches “{trim}”.'**
  String noChatMatches(Object trim);

  /// No description provided for @addAMessageOptional.
  ///
  /// In en, this message translates to:
  /// **'Add a message (optional)'**
  String get addAMessageOptional;

  /// No description provided for @pickOneOrMoreChats.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more chats'**
  String get pickOneOrMoreChats;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @forward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forward;

  /// No description provided for @someone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From {who}'**
  String from(Object who);

  /// No description provided for @n1File.
  ///
  /// In en, this message translates to:
  /// **'1 file'**
  String get n1File;

  /// No description provided for @attachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get attachment;

  /// No description provided for @yourAssistant.
  ///
  /// In en, this message translates to:
  /// **'Your assistant'**
  String get yourAssistant;

  /// No description provided for @directChat.
  ///
  /// In en, this message translates to:
  /// **'Direct chat'**
  String get directChat;

  /// No description provided for @room.
  ///
  /// In en, this message translates to:
  /// **'Room · {spaceName}'**
  String room(Object spaceName);

  /// No description provided for @video2.
  ///
  /// In en, this message translates to:
  /// **'Video · {humanSize}'**
  String video2(Object humanSize);

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio · {humanSize}'**
  String audio(Object humanSize);

  /// No description provided for @link.
  ///
  /// In en, this message translates to:
  /// **'Link · {humanSize}'**
  String link(Object humanSize);

  /// No description provided for @gif.
  ///
  /// In en, this message translates to:
  /// **'GIF · {humanSize}'**
  String gif(Object humanSize);

  /// No description provided for @tapToOpen.
  ///
  /// In en, this message translates to:
  /// **'{humanSize} · tap to open'**
  String tapToOpen(Object humanSize);

  /// No description provided for @couldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save {name}'**
  String couldNotSave(Object name);

  /// No description provided for @cannotPlayHere.
  ///
  /// In en, this message translates to:
  /// **'Cannot play here'**
  String get cannotPlayHere;

  /// No description provided for @wasInterrupted.
  ///
  /// In en, this message translates to:
  /// **'{botName} was interrupted'**
  String wasInterrupted(Object botName);

  /// No description provided for @couldnTFinish.
  ///
  /// In en, this message translates to:
  /// **'{botName} couldn’t finish'**
  String couldnTFinish(Object botName);

  /// No description provided for @couldnTFinish2.
  ///
  /// In en, this message translates to:
  /// **'{botName} couldn’t finish: {error}'**
  String couldnTFinish2(Object botName, Object error);

  /// No description provided for @runAgain.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get runAgain;

  /// No description provided for @yesGoAhead.
  ///
  /// In en, this message translates to:
  /// **'Yes, go ahead'**
  String get yesGoAhead;

  /// No description provided for @needsYourGoAhead.
  ///
  /// In en, this message translates to:
  /// **'{agent} needs your go-ahead'**
  String needsYourGoAhead(Object agent);

  /// No description provided for @answer.
  ///
  /// In en, this message translates to:
  /// **'Answer {agent}'**
  String answer(Object agent);

  /// No description provided for @usePlaceholdersForNow.
  ///
  /// In en, this message translates to:
  /// **'Use placeholders for now'**
  String get usePlaceholdersForNow;

  /// No description provided for @closeWork.
  ///
  /// In en, this message translates to:
  /// **'Close work'**
  String get closeWork;

  /// No description provided for @work.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get work;

  /// No description provided for @whatTheRoomSAgentsAre.
  ///
  /// In en, this message translates to:
  /// **'What the room’s agents are doing, and what they did.'**
  String get whatTheRoomSAgentsAre;

  /// No description provided for @noAgentHasWorkedInThis.
  ///
  /// In en, this message translates to:
  /// **'No agent has worked in this room yet.'**
  String get noAgentHasWorkedInThis;

  /// No description provided for @dAgo.
  ///
  /// In en, this message translates to:
  /// **'{inDays} d ago'**
  String dAgo(Object inDays);

  /// No description provided for @minS.
  ///
  /// In en, this message translates to:
  /// **'{inMinutes} min {s} s'**
  String minS(Object inMinutes, Object s);

  /// No description provided for @messageRoom.
  ///
  /// In en, this message translates to:
  /// **'Message room…'**
  String get messageRoom;

  /// No description provided for @someWorkCouldNotBeStopped.
  ///
  /// In en, this message translates to:
  /// **'Some work could not be stopped: only the person who asked for it or a project manager can stop it.'**
  String get someWorkCouldNotBeStopped;

  /// No description provided for @couldNotAnswer.
  ///
  /// In en, this message translates to:
  /// **'Could not answer: {e}'**
  String couldNotAnswer(Object e);

  /// No description provided for @noAgentsInThisWorkspaceTo.
  ///
  /// In en, this message translates to:
  /// **'No agents in this workspace to mention.'**
  String get noAgentsInThisWorkspaceTo;

  /// No description provided for @mentionAnAgent.
  ///
  /// In en, this message translates to:
  /// **'Mention an agent'**
  String get mentionAnAgent;

  /// No description provided for @deleteThisMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete this message?'**
  String get deleteThisMessage;

  /// No description provided for @itIsRemovedForEveryoneIn.
  ///
  /// In en, this message translates to:
  /// **'It is removed for everyone in the chat.'**
  String get itIsRemovedForEveryoneIn;

  /// No description provided for @reacted.
  ///
  /// In en, this message translates to:
  /// **'Reacted {emoji}'**
  String reacted(Object emoji);

  /// No description provided for @couldNotReact.
  ///
  /// In en, this message translates to:
  /// **'Could not react: {e}'**
  String couldNotReact(Object e);

  /// No description provided for @hiddenForYou.
  ///
  /// In en, this message translates to:
  /// **'Hidden for you'**
  String get hiddenForYou;

  /// No description provided for @couldNotHide.
  ///
  /// In en, this message translates to:
  /// **'Could not hide: {e}'**
  String couldNotHide(Object e);

  /// No description provided for @keptInYourStorage.
  ///
  /// In en, this message translates to:
  /// **'Kept in your storage'**
  String get keptInYourStorage;

  /// No description provided for @couldNotKeepFiles.
  ///
  /// In en, this message translates to:
  /// **'Could not keep files: {e}'**
  String couldNotKeepFiles(Object e);

  /// No description provided for @editMessage.
  ///
  /// In en, this message translates to:
  /// **'Edit message'**
  String get editMessage;

  /// No description provided for @replyTo.
  ///
  /// In en, this message translates to:
  /// **'Reply to {who}'**
  String replyTo(Object who);

  /// No description provided for @cancelEdit.
  ///
  /// In en, this message translates to:
  /// **'Cancel edit'**
  String get cancelEdit;

  /// No description provided for @cancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get cancelReply;

  /// No description provided for @interactiveUi.
  ///
  /// In en, this message translates to:
  /// **'Interactive UI'**
  String get interactiveUi;

  /// No description provided for @attachment2.
  ///
  /// In en, this message translates to:
  /// **'📎 Attachment'**
  String get attachment2;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @anEarlierMessage.
  ///
  /// In en, this message translates to:
  /// **'An earlier message'**
  String get anEarlierMessage;

  /// No description provided for @addToMessage.
  ///
  /// In en, this message translates to:
  /// **'Add to message'**
  String get addToMessage;

  /// No description provided for @photoGif.
  ///
  /// In en, this message translates to:
  /// **'Photo / GIF'**
  String get photoGif;

  /// No description provided for @audioFile.
  ///
  /// In en, this message translates to:
  /// **'Audio file'**
  String get audioFile;

  /// No description provided for @document.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get document;

  /// No description provided for @projectFolder.
  ///
  /// In en, this message translates to:
  /// **'Project folder'**
  String get projectFolder;

  /// No description provided for @designAMessage.
  ///
  /// In en, this message translates to:
  /// **'Design a message'**
  String get designAMessage;

  /// No description provided for @images.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get images;

  /// No description provided for @videos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videos;

  /// No description provided for @audio2.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio2;

  /// No description provided for @documents.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documents;

  /// No description provided for @readFailed.
  ///
  /// In en, this message translates to:
  /// **'Read failed: {e}'**
  String readFailed(Object e);

  /// No description provided for @thatWasTooShortTapThe.
  ///
  /// In en, this message translates to:
  /// **'That was too short. Tap the mic and speak, then send.'**
  String get thatWasTooShortTapThe;

  /// No description provided for @recordFailed.
  ///
  /// In en, this message translates to:
  /// **'Record failed: {e}'**
  String recordFailed(Object e);

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get uploadFailed;

  /// No description provided for @voiceSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice send failed: {e}'**
  String voiceSendFailed(Object e);

  /// No description provided for @readyToSend.
  ///
  /// In en, this message translates to:
  /// **'ready to send'**
  String get readyToSend;

  /// No description provided for @waitingToStart.
  ///
  /// In en, this message translates to:
  /// **'waiting to start'**
  String get waitingToStart;

  /// No description provided for @isTyping.
  ///
  /// In en, this message translates to:
  /// **'{first} is typing…'**
  String isTyping(Object first);

  /// No description provided for @andAreTyping.
  ///
  /// In en, this message translates to:
  /// **'{value} and {value2} are typing…'**
  String andAreTyping(Object value, Object value2);

  /// No description provided for @severalPeopleAreTyping.
  ///
  /// In en, this message translates to:
  /// **'Several people are typing…'**
  String get severalPeopleAreTyping;

  /// No description provided for @thread.
  ///
  /// In en, this message translates to:
  /// **'Thread · {threadTitle}'**
  String thread(Object threadTitle);

  /// No description provided for @threads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threads;

  /// No description provided for @threadsIn.
  ///
  /// In en, this message translates to:
  /// **'Threads (in “{threadTitle}”)'**
  String threadsIn(Object threadTitle);

  /// No description provided for @roomActions.
  ///
  /// In en, this message translates to:
  /// **'Room actions'**
  String get roomActions;

  /// No description provided for @routines.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get routines;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'Attach file'**
  String get attachFile;

  /// No description provided for @answer2.
  ///
  /// In en, this message translates to:
  /// **'Answer {agent}…'**
  String answer2(Object agent);

  /// No description provided for @stopTheWorkInProgress.
  ///
  /// In en, this message translates to:
  /// **'Stop the work in progress'**
  String get stopTheWorkInProgress;

  /// No description provided for @recordAVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get recordAVoiceMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sandboxService.
  ///
  /// In en, this message translates to:
  /// **'Sandbox service'**
  String get sandboxService;

  /// No description provided for @seen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get seen;

  /// No description provided for @couldNotOpenPreviewTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not open preview. Try again or download the delivered files.'**
  String get couldNotOpenPreviewTryAgain;

  /// No description provided for @openOnTheDesk.
  ///
  /// In en, this message translates to:
  /// **'Open on the desk'**
  String get openOnTheDesk;

  /// No description provided for @openPage.
  ///
  /// In en, this message translates to:
  /// **'Open page'**
  String get openPage;

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get openInBrowser;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @sayHelloOrMentionAnAgent.
  ///
  /// In en, this message translates to:
  /// **'Say hello, or mention an agent with @ to put it to work.'**
  String get sayHelloOrMentionAnAgent;

  /// No description provided for @viewEditHistory.
  ///
  /// In en, this message translates to:
  /// **'View edit history'**
  String get viewEditHistory;

  /// No description provided for @waiting2.
  ///
  /// In en, this message translates to:
  /// **'+{waiting} waiting'**
  String waiting2(Object waiting);

  /// No description provided for @agentContribution.
  ///
  /// In en, this message translates to:
  /// **'Agent contribution'**
  String get agentContribution;

  /// No description provided for @noOutput.
  ///
  /// In en, this message translates to:
  /// **'(no output)'**
  String get noOutput;

  /// No description provided for @downloadedBrowser.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name} (browser)'**
  String downloadedBrowser(Object name);

  /// No description provided for @couldNotLoadThreads.
  ///
  /// In en, this message translates to:
  /// **'Could not load threads: {e}'**
  String couldNotLoadThreads(Object e);

  /// No description provided for @couldNotOpenAThread.
  ///
  /// In en, this message translates to:
  /// **'Could not open a thread: {e}'**
  String couldNotOpenAThread(Object e);

  /// No description provided for @delete4.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String delete4(Object title);

  /// No description provided for @itsMessagesAreDeletedForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Its messages are deleted for everyone, and the agents forget this conversation. The room and its other threads stay.'**
  String get itsMessagesAreDeletedForEveryone;

  /// No description provided for @eachThreadHasItsOwnHistory.
  ///
  /// In en, this message translates to:
  /// **'Each thread has its own history and agent context.'**
  String get eachThreadHasItsOwnHistory;

  /// No description provided for @newThread.
  ///
  /// In en, this message translates to:
  /// **'New thread'**
  String get newThread;

  /// No description provided for @theRoomSMainConversation.
  ///
  /// In en, this message translates to:
  /// **'The room\'\'s main conversation'**
  String get theRoomSMainConversation;

  /// No description provided for @noOtherThreadsYetOpenOne.
  ///
  /// In en, this message translates to:
  /// **'No other threads yet. Open one to start a separate conversation without the room\'\'s history.'**
  String get noOtherThreadsYetOpenOne;

  /// No description provided for @threadOptions.
  ///
  /// In en, this message translates to:
  /// **'Thread options'**
  String get threadOptions;

  /// No description provided for @deleteThread.
  ///
  /// In en, this message translates to:
  /// **'Delete thread'**
  String get deleteThread;

  /// No description provided for @renameThread.
  ///
  /// In en, this message translates to:
  /// **'Rename thread'**
  String get renameThread;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @byTheWay.
  ///
  /// In en, this message translates to:
  /// **'By the way'**
  String get byTheWay;

  /// No description provided for @aQuickSideQuestionNoComputer.
  ///
  /// In en, this message translates to:
  /// **'A quick side question: no computer, and the room’s memory is left out.'**
  String get aQuickSideQuestionNoComputer;

  /// No description provided for @justAsk.
  ///
  /// In en, this message translates to:
  /// **'Just ask'**
  String get justAsk;

  /// No description provided for @answerFromWhatItKnowsNo.
  ///
  /// In en, this message translates to:
  /// **'Answer from what it knows: no computer, memory kept.'**
  String get answerFromWhatItKnowsNo;

  /// No description provided for @freshStart.
  ///
  /// In en, this message translates to:
  /// **'Fresh start'**
  String get freshStart;

  /// No description provided for @workWithoutTheRoomSMemory.
  ///
  /// In en, this message translates to:
  /// **'Work without the room’s memory of earlier conversations.'**
  String get workWithoutTheRoomSMemory;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @mediaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Media unavailable: {e}'**
  String mediaUnavailable(Object e);

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callEnded2.
  ///
  /// In en, this message translates to:
  /// **'Call ended ({end_reason})'**
  String callEnded2(Object end_reason);

  /// No description provided for @connectedSignalingOnlyOnThisPlatform.
  ///
  /// In en, this message translates to:
  /// **'Connected (signaling only on this platform)'**
  String get connectedSignalingOnlyOnThisPlatform;

  /// No description provided for @mediaRunsOnTheMobileDesktop.
  ///
  /// In en, this message translates to:
  /// **'Media runs on the mobile/desktop app.'**
  String get mediaRunsOnTheMobileDesktop;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @cameraOff.
  ///
  /// In en, this message translates to:
  /// **'Camera off'**
  String get cameraOff;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get end;

  /// No description provided for @callFailed.
  ///
  /// In en, this message translates to:
  /// **'Call failed: {e}'**
  String callFailed(Object e);

  /// No description provided for @incomingCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get incomingCall;

  /// No description provided for @incomingVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call'**
  String get incomingVideoCall;

  /// No description provided for @incomingVoiceCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice call'**
  String get incomingVoiceCall;

  /// No description provided for @theChat.
  ///
  /// In en, this message translates to:
  /// **'the chat'**
  String get theChat;

  /// No description provided for @couldNotOpenThatLink.
  ///
  /// In en, this message translates to:
  /// **'Could not open that link.'**
  String get couldNotOpenThatLink;

  /// No description provided for @couldNotReadThatFile.
  ///
  /// In en, this message translates to:
  /// **'Could not read that file.'**
  String get couldNotReadThatFile;

  /// No description provided for @deleteMessages.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} messages?'**
  String deleteMessages(Object count);

  /// No description provided for @itIsRemovedForEveryoneIn2.
  ///
  /// In en, this message translates to:
  /// **'It is removed for everyone in the chat on {platformName}.'**
  String itIsRemovedForEveryoneIn2(Object platformName);

  /// No description provided for @yourAgentsCanNoLongerRead.
  ///
  /// In en, this message translates to:
  /// **'Your agents can no longer read this chat.'**
  String get yourAgentsCanNoLongerRead;

  /// No description provided for @agentDesk.
  ///
  /// In en, this message translates to:
  /// **'Agent desk · {title}'**
  String agentDesk(Object title);

  /// No description provided for @thisChatIsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This chat is not available.'**
  String get thisChatIsNotAvailable;

  /// No description provided for @latestMessages.
  ///
  /// In en, this message translates to:
  /// **'Latest messages'**
  String get latestMessages;

  /// No description provided for @thisIsAMessageRequestNothing.
  ///
  /// In en, this message translates to:
  /// **'This is a message request. Nothing is sent until you reply.'**
  String get thisIsAMessageRequestNothing;

  /// No description provided for @youBlockedThisChat.
  ///
  /// In en, this message translates to:
  /// **'You blocked this chat.'**
  String get youBlockedThisChat;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @askAnAgentAboutThese.
  ///
  /// In en, this message translates to:
  /// **'Ask an agent about these'**
  String get askAnAgentAboutThese;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @searchThisChat.
  ///
  /// In en, this message translates to:
  /// **'Search this chat'**
  String get searchThisChat;

  /// No description provided for @typing.
  ///
  /// In en, this message translates to:
  /// **'{value} {value2} typing…'**
  String typing(Object value, Object value2);

  /// No description provided for @yourAgentsMayReadThisChat.
  ///
  /// In en, this message translates to:
  /// **'Your agents may read this chat'**
  String get yourAgentsMayReadThisChat;

  /// No description provided for @agentsHaveNoAccessToThis.
  ///
  /// In en, this message translates to:
  /// **'Agents have no access to this chat'**
  String get agentsHaveNoAccessToThis;

  /// No description provided for @agentDesk2.
  ///
  /// In en, this message translates to:
  /// **'Agent desk'**
  String get agentDesk2;

  /// No description provided for @stopAgentsReadingThisChat.
  ///
  /// In en, this message translates to:
  /// **'Stop agents reading this chat'**
  String get stopAgentsReadingThisChat;

  /// No description provided for @clearWhatIAskedAgentsHere.
  ///
  /// In en, this message translates to:
  /// **'Clear what I asked agents here'**
  String get clearWhatIAskedAgentsHere;

  /// No description provided for @sayHelloOn.
  ///
  /// In en, this message translates to:
  /// **'Say hello on {platformName}.'**
  String sayHelloOn(Object platformName);

  /// No description provided for @typeToSearch.
  ///
  /// In en, this message translates to:
  /// **'Type to search'**
  String get typeToSearch;

  /// No description provided for @olderMatch.
  ///
  /// In en, this message translates to:
  /// **'Older match'**
  String get olderMatch;

  /// No description provided for @newerMatch.
  ///
  /// In en, this message translates to:
  /// **'Newer match'**
  String get newerMatch;

  /// No description provided for @n1UnreadMessage.
  ///
  /// In en, this message translates to:
  /// **'1 unread message'**
  String get n1UnreadMessage;

  /// No description provided for @unreadMessages.
  ///
  /// In en, this message translates to:
  /// **'{count} unread messages'**
  String unreadMessages(Object count);

  /// No description provided for @sendTo.
  ///
  /// In en, this message translates to:
  /// **'Send to {platformName}'**
  String sendTo(Object platformName);

  /// No description provided for @thisChatTakesTextOnly.
  ///
  /// In en, this message translates to:
  /// **'This chat takes text only.'**
  String get thisChatTakesTextOnly;

  /// No description provided for @howDoYouWantToConnect.
  ///
  /// In en, this message translates to:
  /// **'How do you want to connect?'**
  String get howDoYouWantToConnect;

  /// No description provided for @copyTheCode.
  ///
  /// In en, this message translates to:
  /// **'Copy the code'**
  String get copyTheCode;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get codeCopied;

  /// No description provided for @thisKindOfSignInStep.
  ///
  /// In en, this message translates to:
  /// **'This kind of sign-in step ({type}) is not supported in this version of the app.'**
  String thisKindOfSignInStep(Object type);

  /// No description provided for @waitingForYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you…'**
  String get waitingForYou;

  /// No description provided for @theAddressWasCopiedOpenIt.
  ///
  /// In en, this message translates to:
  /// **'The address was copied: open it in a private window.'**
  String get theAddressWasCopiedOpenIt;

  /// No description provided for @thisSignInStepDidNot.
  ///
  /// In en, this message translates to:
  /// **'This sign-in step did not say what it needs. Try again later.'**
  String get thisSignInStepDidNot;

  /// No description provided for @signsInOnItsOwnWeb.
  ///
  /// In en, this message translates to:
  /// **'{platformName} signs in on its own web page, and a web page cannot read another site\'\'s cookies. So do this on a computer, then paste the result here:'**
  String signsInOnItsOwnWeb(Object platformName);

  /// No description provided for @openTheSignInPage.
  ///
  /// In en, this message translates to:
  /// **'Open the sign-in page'**
  String get openTheSignInPage;

  /// No description provided for @copyTheAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy the address'**
  String get copyTheAddress;

  /// No description provided for @addressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied.'**
  String get addressCopied;

  /// No description provided for @thisNetworkAlsoNeedsAScript.
  ///
  /// In en, this message translates to:
  /// **'This network also needs a script to run on its page, which pasting cannot do: it may not work from here.'**
  String get thisNetworkAlsoNeedsAScript;

  /// No description provided for @curlHttpsHCookie.
  ///
  /// In en, this message translates to:
  /// **'curl \'\'https://…\'\' -H \'\'cookie: …\'\''**
  String get curlHttpsHCookie;

  /// No description provided for @whatYouPasteIsSentTo.
  ///
  /// In en, this message translates to:
  /// **'What you paste is sent to your own server only, to sign you in. It is not stored by this app.'**
  String get whatYouPasteIsSentTo;

  /// No description provided for @messenger.
  ///
  /// In en, this message translates to:
  /// **'Messenger'**
  String get messenger;

  /// No description provided for @googleVoice.
  ///
  /// In en, this message translates to:
  /// **'Google Voice'**
  String get googleVoice;

  /// No description provided for @webPage.
  ///
  /// In en, this message translates to:
  /// **'Web page'**
  String get webPage;

  /// No description provided for @showCode.
  ///
  /// In en, this message translates to:
  /// **'Show code'**
  String get showCode;

  /// No description provided for @runPage.
  ///
  /// In en, this message translates to:
  /// **'Run page'**
  String get runPage;

  /// No description provided for @runsWithNoNetworkLinksOpen.
  ///
  /// In en, this message translates to:
  /// **'Runs with no network. Links open only when you tap them.'**
  String get runsWithNoNetworkLinksOpen;

  /// No description provided for @file2.
  ///
  /// In en, this message translates to:
  /// **'File…'**
  String get file2;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect {label}?'**
  String disconnect(Object label);

  /// No description provided for @itsChatsStopAppearingInYour.
  ///
  /// In en, this message translates to:
  /// **'Its chats stop appearing in your Chats and {name} will no longer be read or written from here. Nothing is deleted from {name2} itself.'**
  String itsChatsStopAppearingInYour(Object name, Object name2);

  /// No description provided for @disconnect2.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect2;

  /// No description provided for @messengers.
  ///
  /// In en, this message translates to:
  /// **'Messengers'**
  String get messengers;

  /// No description provided for @openBuddyV1HealthOnThis.
  ///
  /// In en, this message translates to:
  /// **'Open /_buddy/v1/health on this address: it should answer \'{\'\"status\":\"ok\"\'}\'. If it shows the app\'\'s own page, this was deployed from app/Dockerfile (the app alone): build the Dockerfile in the repository root. Which networks are on is set with BUDDY_BRIDGES.'**
  String get openBuddyV1HealthOnThis;

  /// No description provided for @theMessengerGatewayDidNotAnswer.
  ///
  /// In en, this message translates to:
  /// **'The messenger gateway did not answer'**
  String get theMessengerGatewayDidNotAnswer;

  /// No description provided for @messengersNeedTheBuddyContainerWith.
  ///
  /// In en, this message translates to:
  /// **'Messengers need the Buddy container with its /_buddy/ route.'**
  String get messengersNeedTheBuddyContainerWith;

  /// No description provided for @yourAccounts.
  ///
  /// In en, this message translates to:
  /// **'Your accounts'**
  String get yourAccounts;

  /// No description provided for @theirChatsAreInYourChats.
  ///
  /// In en, this message translates to:
  /// **'Their chats are in your Chats tab. Disconnecting deletes nothing from the messenger.'**
  String get theirChatsAreInYourChats;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @addAMessenger.
  ///
  /// In en, this message translates to:
  /// **'Add a messenger'**
  String get addAMessenger;

  /// No description provided for @onceConnectedAMessengerSChats.
  ///
  /// In en, this message translates to:
  /// **'Once connected, a messenger\'\'s chats appear in your Chats tab beside your agents, people and rooms.'**
  String get onceConnectedAMessengerSChats;

  /// No description provided for @nothingToConnectYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing to connect yet'**
  String get nothingToConnectYet;

  /// No description provided for @noMessengerIsTurnedOnOn.
  ///
  /// In en, this message translates to:
  /// **'No messenger is turned on on this server.'**
  String get noMessengerIsTurnedOnOn;

  /// No description provided for @notAvailableHere.
  ///
  /// In en, this message translates to:
  /// **'Not available here'**
  String get notAvailableHere;

  /// No description provided for @needs.
  ///
  /// In en, this message translates to:
  /// **' (needs {value})'**
  String needs(Object value);

  /// No description provided for @notTurnedOnOnThisServer.
  ///
  /// In en, this message translates to:
  /// **'Not turned on on this server{needs}.'**
  String notTurnedOnOnThisServer(Object needs);

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available.'**
  String get notAvailable;

  /// No description provided for @connectYourAccountsTheirChatsJoin.
  ///
  /// In en, this message translates to:
  /// **'Connect your accounts. Their chats join your Chats tab.'**
  String get connectYourAccountsTheirChatsJoin;

  /// No description provided for @messengersAreNotAvailableOnThis.
  ///
  /// In en, this message translates to:
  /// **'Messengers are not available on this server.'**
  String get messengersAreNotAvailableOnThis;

  /// No description provided for @followTheStepsToConnectYour.
  ///
  /// In en, this message translates to:
  /// **'Follow the steps to connect your account.'**
  String get followTheStepsToConnectYour;

  /// No description provided for @linkThisAppAsADevice.
  ///
  /// In en, this message translates to:
  /// **'Link this app as a device: scan a QR code in WhatsApp (Settings → Linked devices), or enter a pairing code on your phone.'**
  String get linkThisAppAsADevice;

  /// No description provided for @signInWithYourPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone number and the code Telegram sends you, or scan a QR code from the Telegram app.'**
  String get signInWithYourPhoneNumber;

  /// No description provided for @onYourPhoneOpenSignalSettings.
  ///
  /// In en, this message translates to:
  /// **'On your phone open Signal → Settings → Linked devices → +, then scan the code shown here.'**
  String get onYourPhoneOpenSignalSettings;

  /// No description provided for @signInToMessengerOnA.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Messenger on a computer and paste the request here, or use your email and password with Messenger Lite.'**
  String get signInToMessengerOnA;

  /// No description provided for @signInToInstagramOnA.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Instagram on a computer and paste the request here.'**
  String get signInToInstagramOnA;

  /// No description provided for @signInWithYourGoogleAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your Google account on a computer and paste the request here, then tap the emoji shown on your phone.'**
  String get signInWithYourGoogleAccount;

  /// No description provided for @pasteYourDiscordUserTokenIt.
  ///
  /// In en, this message translates to:
  /// **'Paste your Discord user token. It gives full access to your account (and Discord\'\'s rules discourage using it), so treat it like a password.'**
  String get pasteYourDiscordUserTokenIt;

  /// No description provided for @signInWithAnEmailLink.
  ///
  /// In en, this message translates to:
  /// **'Sign in with an email link, a token from your browser, or your Slack app tokens.'**
  String get signInWithAnEmailLink;

  /// No description provided for @signInToXOnA.
  ///
  /// In en, this message translates to:
  /// **'Sign in to X on a computer and paste the request here, or use your password.'**
  String get signInToXOnA;

  /// No description provided for @signInToLinkedinOnA.
  ///
  /// In en, this message translates to:
  /// **'Sign in to LinkedIn on a computer and paste the request here, or use your password.'**
  String get signInToLinkedinOnA;

  /// No description provided for @youWillSignInWithYour.
  ///
  /// In en, this message translates to:
  /// **'You will sign in with your Google account.'**
  String get youWillSignInWithYour;

  /// No description provided for @useYourHandleAndAnApp.
  ///
  /// In en, this message translates to:
  /// **'Use your handle and an app password.'**
  String get useYourHandleAndAnApp;

  /// No description provided for @useYourZulipAddressAndAn.
  ///
  /// In en, this message translates to:
  /// **'Use your Zulip address and an API key.'**
  String get useYourZulipAddressAndAn;

  /// No description provided for @chooseANetworkAndANickname.
  ///
  /// In en, this message translates to:
  /// **'Choose a network and a nickname.'**
  String get chooseANetworkAndANickname;

  /// No description provided for @qrCodeToScanWithYour.
  ///
  /// In en, this message translates to:
  /// **'QR code to scan with your phone'**
  String get qrCodeToScanWithYour;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting;

  /// No description provided for @onlyVisibleToYouNotSent.
  ///
  /// In en, this message translates to:
  /// **'Only visible to you — not sent to {platformName}'**
  String onlyVisibleToYouNotSent(Object platformName);

  /// No description provided for @letYourAgentsReadThisChat.
  ///
  /// In en, this message translates to:
  /// **'Let your agents read this chat?'**
  String get letYourAgentsReadThisChat;

  /// No description provided for @whenYouAskAnAgentAbout.
  ///
  /// In en, this message translates to:
  /// **'When you ask an agent about \"{chatTitle}\", the messages you choose are sent to your Decillion to be read and answered.'**
  String whenYouAskAnAgentAbout(Object chatTitle);

  /// No description provided for @allowForThisChat.
  ///
  /// In en, this message translates to:
  /// **'Allow for this chat'**
  String get allowForThisChat;

  /// No description provided for @onlyWhenYouAskAgentsDo.
  ///
  /// In en, this message translates to:
  /// **'Only when you ask. Agents do not read this chat on their own.'**
  String get onlyWhenYouAskAgentsDo;

  /// No description provided for @whatTheyWriteStaysWithYou.
  ///
  /// In en, this message translates to:
  /// **'What they write stays with you. It is never sent to {platformName} or to anyone in this chat.'**
  String whatTheyWriteStaysWithYou(Object platformName);

  /// No description provided for @sendingSomethingIsAlwaysYourOwn.
  ///
  /// In en, this message translates to:
  /// **'Sending something is always your own, separate action.'**
  String get sendingSomethingIsAlwaysYourOwn;

  /// No description provided for @youCanTurnThisOffFor.
  ///
  /// In en, this message translates to:
  /// **'You can turn this off for this chat at any time.'**
  String get youCanTurnThisOffFor;

  /// No description provided for @askAnAgent.
  ///
  /// In en, this message translates to:
  /// **'Ask an agent'**
  String get askAnAgent;

  /// No description provided for @ask.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get ask;

  /// No description provided for @whatShouldItDo.
  ///
  /// In en, this message translates to:
  /// **'What should it do?'**
  String get whatShouldItDo;

  /// No description provided for @askAnythingAboutThisConversation.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about this conversation'**
  String get askAnythingAboutThisConversation;

  /// No description provided for @decillionYours.
  ///
  /// In en, this message translates to:
  /// **'Decillion (yours)'**
  String get decillionYours;

  /// No description provided for @useMyComputer.
  ///
  /// In en, this message translates to:
  /// **'Use my computer'**
  String get useMyComputer;

  /// No description provided for @letsItRunCodeAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Lets it run code and open files on your personal computer.'**
  String get letsItRunCodeAndOpen;

  /// No description provided for @sendToAsYou.
  ///
  /// In en, this message translates to:
  /// **'Send to {platformName} as you?'**
  String sendToAsYou(Object platformName);

  /// No description provided for @thisWillBeSentNowAnd.
  ///
  /// In en, this message translates to:
  /// **'This will be sent now, and the people in this chat will see it as your message:\n\n“{text}”'**
  String thisWillBeSentNowAnd(Object text);

  /// No description provided for @working.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get working;

  /// No description provided for @thisDidNotFinish.
  ///
  /// In en, this message translates to:
  /// **'This did not finish.'**
  String get thisDidNotFinish;

  /// No description provided for @stopped2.
  ///
  /// In en, this message translates to:
  /// **'Stopped.'**
  String get stopped2;

  /// No description provided for @useAsDraft.
  ///
  /// In en, this message translates to:
  /// **'Use as draft'**
  String get useAsDraft;

  /// No description provided for @sendAsMe.
  ///
  /// In en, this message translates to:
  /// **'Send as me…'**
  String get sendAsMe;

  /// No description provided for @answer3.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get answer3;

  /// No description provided for @noneOfYourConnectedMessengersCan.
  ///
  /// In en, this message translates to:
  /// **'None of your connected messengers can start a chat from here.'**
  String get noneOfYourConnectedMessengersCan;

  /// No description provided for @theChatWasMadeItWill.
  ///
  /// In en, this message translates to:
  /// **'The chat was made. It will appear in a moment.'**
  String get theChatWasMadeItWill;

  /// No description provided for @newMessengerChat.
  ///
  /// In en, this message translates to:
  /// **'New messenger chat'**
  String get newMessengerChat;

  /// No description provided for @messageSomeoneOnOneOfYour.
  ///
  /// In en, this message translates to:
  /// **'Message someone on one of your connected messengers.'**
  String get messageSomeoneOnOneOfYour;

  /// No description provided for @startChat.
  ///
  /// In en, this message translates to:
  /// **'Start chat'**
  String get startChat;

  /// No description provided for @who.
  ///
  /// In en, this message translates to:
  /// **'Who?'**
  String get who;

  /// No description provided for @photosAndVideos.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos'**
  String get photosAndVideos;

  /// No description provided for @thatFileIsTooBigFor.
  ///
  /// In en, this message translates to:
  /// **'That file is too big for {platformName} here (the limit is {mb} MB).'**
  String thatFileIsTooBigFor(Object platformName, Object mb);

  /// No description provided for @newPoll.
  ///
  /// In en, this message translates to:
  /// **'New poll'**
  String get newPoll;

  /// No description provided for @peopleInTheChatCanVote.
  ///
  /// In en, this message translates to:
  /// **'People in the chat can vote from their own app.'**
  String get peopleInTheChatCanVote;

  /// No description provided for @sendPoll.
  ///
  /// In en, this message translates to:
  /// **'Send poll'**
  String get sendPoll;

  /// No description provided for @option.
  ///
  /// In en, this message translates to:
  /// **'Option {value}'**
  String option(Object value);

  /// No description provided for @removeOption.
  ///
  /// In en, this message translates to:
  /// **'Remove option {value}'**
  String removeOption(Object value);

  /// No description provided for @twoOptionsAreTheSame.
  ///
  /// In en, this message translates to:
  /// **'Two options are the same.'**
  String get twoOptionsAreTheSame;

  /// No description provided for @addOption.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get addOption;

  /// No description provided for @allowSeveralAnswers.
  ///
  /// In en, this message translates to:
  /// **'Allow several answers'**
  String get allowSeveralAnswers;

  /// No description provided for @hideResultsUntilThePollEnds.
  ///
  /// In en, this message translates to:
  /// **'Hide results until the poll ends'**
  String get hideResultsUntilThePollEnds;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @jan.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get jan;

  /// No description provided for @feb.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get feb;

  /// No description provided for @mar.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get mar;

  /// No description provided for @apr.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get apr;

  /// No description provided for @may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// No description provided for @jun.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get jun;

  /// No description provided for @jul.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get jul;

  /// No description provided for @aug.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get aug;

  /// No description provided for @sep.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get sep;

  /// No description provided for @oct.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get oct;

  /// No description provided for @nov.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get nov;

  /// No description provided for @dec.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get dec;

  /// No description provided for @editingMessage.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get editingMessage;

  /// No description provided for @replyTo2.
  ///
  /// In en, this message translates to:
  /// **'Reply to {name}'**
  String replyTo2(Object name);

  /// No description provided for @attach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get attach;

  /// No description provided for @askAnAgentOnlyYouSee.
  ///
  /// In en, this message translates to:
  /// **'Ask an agent (only you see this)'**
  String get askAnAgentOnlyYouSee;

  /// No description provided for @message3.
  ///
  /// In en, this message translates to:
  /// **'Message {platformName}'**
  String message3(Object platformName);

  /// No description provided for @saveEdit.
  ///
  /// In en, this message translates to:
  /// **'Save edit'**
  String get saveEdit;

  /// No description provided for @spoilerTapToShow.
  ///
  /// In en, this message translates to:
  /// **'Spoiler · tap to show'**
  String get spoilerTapToShow;

  /// No description provided for @removeReaction.
  ///
  /// In en, this message translates to:
  /// **'Remove reaction {e}'**
  String removeReaction(Object e);

  /// No description provided for @react.
  ///
  /// In en, this message translates to:
  /// **'React {e}'**
  String react(Object e);

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @askAnAgentAboutThis.
  ///
  /// In en, this message translates to:
  /// **'Ask an agent about this'**
  String get askAnAgentAboutThis;

  /// No description provided for @onlyYouSeeTheAnswer.
  ///
  /// In en, this message translates to:
  /// **'Only you see the answer'**
  String get onlyYouSeeTheAnswer;

  /// No description provided for @messageDetails.
  ///
  /// In en, this message translates to:
  /// **'Message details'**
  String get messageDetails;

  /// No description provided for @reactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get reactions;

  /// No description provided for @thisMessageWasDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get thisMessageWasDeleted;

  /// No description provided for @earlierMessage.
  ///
  /// In en, this message translates to:
  /// **'Earlier message'**
  String get earlierMessage;

  /// No description provided for @notLoaded.
  ///
  /// In en, this message translates to:
  /// **'Not loaded'**
  String get notLoaded;

  /// No description provided for @edited.
  ///
  /// In en, this message translates to:
  /// **'edited · '**
  String get edited;

  /// No description provided for @theNetwork.
  ///
  /// In en, this message translates to:
  /// **'the network'**
  String get theNetwork;

  /// No description provided for @sentHasNotConfirmedItYet.
  ///
  /// In en, this message translates to:
  /// **'Sent. {network} has not confirmed it yet.'**
  String sentHasNotConfirmedItYet(Object network);

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @addPeople.
  ///
  /// In en, this message translates to:
  /// **'Add people'**
  String get addPeople;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added {label}.'**
  String added(Object label);

  /// No description provided for @addedPeople.
  ///
  /// In en, this message translates to:
  /// **'Added {added} people.'**
  String addedPeople(Object added);

  /// No description provided for @removeAsAdmin.
  ///
  /// In en, this message translates to:
  /// **'Remove as admin'**
  String get removeAsAdmin;

  /// No description provided for @makeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get makeAdmin;

  /// No description provided for @cancelInvitation.
  ///
  /// In en, this message translates to:
  /// **'Cancel invitation'**
  String get cancelInvitation;

  /// No description provided for @removeFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get removeFromGroup;

  /// No description provided for @isNoLongerAnAdmin.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer an admin.'**
  String isNoLongerAnAdmin(Object name);

  /// No description provided for @isAnAdminNow.
  ///
  /// In en, this message translates to:
  /// **'{name} is an admin now.'**
  String isAnAdminNow(Object name);

  /// No description provided for @remove3.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String remove3(Object name);

  /// No description provided for @theyWillBeTakenOutOf.
  ///
  /// In en, this message translates to:
  /// **'They will be taken out of the group on {network}.'**
  String theyWillBeTakenOutOf(Object network);

  /// No description provided for @wasRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} was removed.'**
  String wasRemoved(Object name);

  /// No description provided for @leave2.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}?'**
  String leave2(Object name);

  /// No description provided for @youWillLeaveTheGroupOn.
  ///
  /// In en, this message translates to:
  /// **'You will leave the group on {network} and stop getting its messages.'**
  String youWillLeaveTheGroupOn(Object network);

  /// No description provided for @sentHasNotConfirmedThatYou.
  ///
  /// In en, this message translates to:
  /// **'Sent. {network} has not confirmed that you left yet.'**
  String sentHasNotConfirmedThatYou(Object network);

  /// No description provided for @youLeft.
  ///
  /// In en, this message translates to:
  /// **'You left {name}.'**
  String youLeft(Object name);

  /// No description provided for @groupInfo.
  ///
  /// In en, this message translates to:
  /// **'Group info'**
  String get groupInfo;

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @invited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get invited;

  /// No description provided for @editGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get editGroup;

  /// No description provided for @changePicture.
  ///
  /// In en, this message translates to:
  /// **'Change picture'**
  String get changePicture;

  /// No description provided for @newPictureChosen.
  ///
  /// In en, this message translates to:
  /// **'New picture chosen'**
  String get newPictureChosen;

  /// No description provided for @topic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get topic;

  /// No description provided for @noOneOnIsCalledThat.
  ///
  /// In en, this message translates to:
  /// **'No one on {name} is called that.'**
  String noOneOnIsCalledThat(Object name);

  /// No description provided for @peopleOn.
  ///
  /// In en, this message translates to:
  /// **'People on {name}.'**
  String peopleOn(Object name);

  /// No description provided for @namePhoneNumberOrUsername.
  ///
  /// In en, this message translates to:
  /// **'Name, phone number or username'**
  String get namePhoneNumberOrUsername;

  /// No description provided for @find.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get find;

  /// No description provided for @found.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get found;

  /// No description provided for @contacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contacts;

  /// No description provided for @typeWhoToAddAndPress.
  ///
  /// In en, this message translates to:
  /// **'Type who to add and press Find.'**
  String get typeWhoToAddAndPress;

  /// No description provided for @noneOfYourConnectedMessengersCan2.
  ///
  /// In en, this message translates to:
  /// **'None of your connected messengers can make a group from here.'**
  String get noneOfYourConnectedMessengersCan2;

  /// No description provided for @theGroupWasMadeButNot.
  ///
  /// In en, this message translates to:
  /// **'The group was made, but not everyone could be added.\n{value}'**
  String theGroupWasMadeButNot(Object value);

  /// No description provided for @theGroupWasMadeItWill.
  ///
  /// In en, this message translates to:
  /// **'The group was made. It will appear in a moment.'**
  String get theGroupWasMadeItWill;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// No description provided for @kindOfGroup.
  ///
  /// In en, this message translates to:
  /// **'Kind of group'**
  String get kindOfGroup;

  /// No description provided for @nameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get nameOptional;

  /// No description provided for @topicOptional.
  ///
  /// In en, this message translates to:
  /// **'Topic (optional)'**
  String get topicOptional;

  /// No description provided for @usernameOptional.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get usernameOptional;

  /// No description provided for @disappearingMessages.
  ///
  /// In en, this message translates to:
  /// **'Disappearing messages'**
  String get disappearingMessages;

  /// No description provided for @noOneYet.
  ///
  /// In en, this message translates to:
  /// **'No one yet.'**
  String get noOneYet;

  /// No description provided for @thisKindOfGroupStartsWith.
  ///
  /// In en, this message translates to:
  /// **'This kind of group starts with just you.'**
  String get thisKindOfGroupStartsWith;

  /// No description provided for @createGroupOn.
  ///
  /// In en, this message translates to:
  /// **'Create group on {name}'**
  String createGroupOn(Object name);

  /// No description provided for @people2.
  ///
  /// In en, this message translates to:
  /// **'People ({value})'**
  String people2(Object value);

  /// No description provided for @groupPicture.
  ///
  /// In en, this message translates to:
  /// **'Group picture'**
  String get groupPicture;

  /// No description provided for @finalResults.
  ///
  /// In en, this message translates to:
  /// **'Final results'**
  String get finalResults;

  /// No description provided for @resultsAreHiddenUntilThePoll.
  ///
  /// In en, this message translates to:
  /// **'Results are hidden until the poll ends'**
  String get resultsAreHiddenUntilThePoll;

  /// No description provided for @selectOne.
  ///
  /// In en, this message translates to:
  /// **'Select one'**
  String get selectOne;

  /// No description provided for @selectUpTo.
  ///
  /// In en, this message translates to:
  /// **'Select up to {maxSelections}'**
  String selectUpTo(Object maxSelections);

  /// No description provided for @vote.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get vote;

  /// No description provided for @n1PersonVoted.
  ///
  /// In en, this message translates to:
  /// **'1 person voted'**
  String get n1PersonVoted;

  /// No description provided for @peopleVoted.
  ///
  /// In en, this message translates to:
  /// **'{voters} people voted'**
  String peopleVoted(Object voters);

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @theCodeDoesNotMatchIts.
  ///
  /// In en, this message translates to:
  /// **'the code does not match its hash'**
  String get theCodeDoesNotMatchIts;

  /// No description provided for @identity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get identity;

  /// No description provided for @emailStatus.
  ///
  /// In en, this message translates to:
  /// **'Email status'**
  String get emailStatus;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @notVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get notVerified;

  /// No description provided for @signInMethod.
  ///
  /// In en, this message translates to:
  /// **'Sign-in method'**
  String get signInMethod;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @sendVerificationEmail.
  ///
  /// In en, this message translates to:
  /// **'Send verification email'**
  String get sendVerificationEmail;

  /// No description provided for @editIdentity.
  ///
  /// In en, this message translates to:
  /// **'Edit identity'**
  String get editIdentity;

  /// No description provided for @usernameAndEmail.
  ///
  /// In en, this message translates to:
  /// **'Username and email'**
  String get usernameAndEmail;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get pushNotifications;

  /// No description provided for @keepsProjectInvitationsDirectMessagesAnd.
  ///
  /// In en, this message translates to:
  /// **'Keeps project invitations, direct messages and agent events in sync on this device.'**
  String get keepsProjectInvitationsDirectMessagesAnd;

  /// No description provided for @enableOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'Enable on this device'**
  String get enableOnThisDevice;

  /// No description provided for @disableOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'Disable on this device'**
  String get disableOnThisDevice;

  /// No description provided for @dangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get dangerZone;

  /// No description provided for @permanentlyDeletesYourIdentityProjectsOwned.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes your identity, projects owned only by you, and wallet access.'**
  String get permanentlyDeletesYourIdentityProjectsOwned;

  /// No description provided for @addCredits.
  ///
  /// In en, this message translates to:
  /// **'Add credits'**
  String get addCredits;

  /// No description provided for @buyWithBale.
  ///
  /// In en, this message translates to:
  /// **'Buy with Bale'**
  String get buyWithBale;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available balance'**
  String get availableBalance;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @creditsThatExpire.
  ///
  /// In en, this message translates to:
  /// **'Credits that expire'**
  String get creditsThatExpire;

  /// No description provided for @grantedCreditsAreUsedFirstAnd.
  ///
  /// In en, this message translates to:
  /// **'Granted credits are used first and lapse on their date if any are left.'**
  String get grantedCreditsAreUsedFirstAnd;

  /// No description provided for @expires2.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String expires2(Object date);

  /// No description provided for @complimentaryCredits.
  ///
  /// In en, this message translates to:
  /// **'Complimentary credits'**
  String get complimentaryCredits;

  /// No description provided for @askTheNodeAdminForFree.
  ///
  /// In en, this message translates to:
  /// **'Ask the node admin for free credits'**
  String get askTheNodeAdminForFree;

  /// No description provided for @yourRequestIsWaitingForReview.
  ///
  /// In en, this message translates to:
  /// **'Your request is waiting for review'**
  String get yourRequestIsWaitingForReview;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @latestOfEntries.
  ///
  /// In en, this message translates to:
  /// **'Latest {shown} of {count} entries.'**
  String latestOfEntries(Object shown, Object count);

  /// No description provided for @noWalletActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No wallet activity yet'**
  String get noWalletActivityYet;

  /// No description provided for @topUpsGrantsAndSpendingWill.
  ///
  /// In en, this message translates to:
  /// **'Top-ups, grants and spending will appear here.'**
  String get topUpsGrantsAndSpendingWill;

  /// No description provided for @walletEntry.
  ///
  /// In en, this message translates to:
  /// **'Wallet entry'**
  String get walletEntry;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @usageByProject.
  ///
  /// In en, this message translates to:
  /// **'Usage by project'**
  String get usageByProject;

  /// No description provided for @totalAcrossProjects2.
  ///
  /// In en, this message translates to:
  /// **'Total {credits} ({usd}) across {count} projects.'**
  String totalAcrossProjects2(Object credits, Object usd, Object count);

  /// No description provided for @noProjectUsageYet.
  ///
  /// In en, this message translates to:
  /// **'No project usage yet'**
  String get noProjectUsageYet;

  /// No description provided for @agentModels.
  ///
  /// In en, this message translates to:
  /// **'Agent {credits} · Models {credits2}'**
  String agentModels(Object credits, Object credits2);

  /// No description provided for @reservedForActiveWork.
  ///
  /// In en, this message translates to:
  /// **'Reserved for active work'**
  String get reservedForActiveWork;

  /// No description provided for @lifetimeBought.
  ///
  /// In en, this message translates to:
  /// **'Lifetime bought'**
  String get lifetimeBought;

  /// No description provided for @creditPacks.
  ///
  /// In en, this message translates to:
  /// **'{count} credit packs'**
  String creditPacks(Object count);

  /// No description provided for @lifetimeSpent.
  ///
  /// In en, this message translates to:
  /// **'Lifetime spent'**
  String get lifetimeSpent;

  /// No description provided for @acrossProjects.
  ///
  /// In en, this message translates to:
  /// **'Across projects'**
  String get acrossProjects;

  /// No description provided for @noWalletActivityYet2.
  ///
  /// In en, this message translates to:
  /// **'No wallet activity yet.'**
  String get noWalletActivityYet2;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @totalSpend.
  ///
  /// In en, this message translates to:
  /// **'Total spend'**
  String get totalSpend;

  /// No description provided for @withRecordedUsage.
  ///
  /// In en, this message translates to:
  /// **'With recorded usage'**
  String get withRecordedUsage;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @billableActivity.
  ///
  /// In en, this message translates to:
  /// **'Billable activity'**
  String get billableActivity;

  /// No description provided for @noProjectUsageYet2.
  ///
  /// In en, this message translates to:
  /// **'No project usage yet.'**
  String get noProjectUsageYet2;

  /// No description provided for @askTheNodeAdminForFree2.
  ///
  /// In en, this message translates to:
  /// **'Ask the node admin for free credits when you need them.'**
  String get askTheNodeAdminForFree2;

  /// No description provided for @youHaveARequestWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'You have a request waiting for review.'**
  String get youHaveARequestWaitingFor;

  /// No description provided for @requestPending.
  ///
  /// In en, this message translates to:
  /// **'Request pending'**
  String get requestPending;

  /// No description provided for @applyForCredits.
  ///
  /// In en, this message translates to:
  /// **'Apply for credits'**
  String get applyForCredits;

  /// No description provided for @signInIdentity.
  ///
  /// In en, this message translates to:
  /// **'Sign-in identity'**
  String get signInIdentity;

  /// No description provided for @authentication.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get authentication;

  /// No description provided for @profileAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Profile and password'**
  String get profileAndPassword;

  /// No description provided for @keepProjectInvitationsDirectMessagesAnd.
  ///
  /// In en, this message translates to:
  /// **'Keep project invitations, direct messages and agent events in sync.'**
  String get keepProjectInvitationsDirectMessagesAnd;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get enableNotifications;

  /// No description provided for @disable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get disable;

  /// No description provided for @permanentlyDeleteYourIdentityProjectsOwned.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete your identity, projects owned only by you, and wallet access.'**
  String get permanentlyDeleteYourIdentityProjectsOwned;

  /// No description provided for @invitations.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get invitations;

  /// No description provided for @projectInvitationsWaitingForYou.
  ///
  /// In en, this message translates to:
  /// **'Project invitations waiting for you'**
  String get projectInvitationsWaitingForYou;

  /// No description provided for @balanceActivityTopUpsAndProject.
  ///
  /// In en, this message translates to:
  /// **'Balance, activity, top-ups and project usage'**
  String get balanceActivityTopUpsAndProject;

  /// No description provided for @projectSpendEventsAndModelToken.
  ///
  /// In en, this message translates to:
  /// **'Project spend, events and model token accounting'**
  String get projectSpendEventsAndModelToken;

  /// No description provided for @signInIdentityPasswordAndAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign-in identity, password and account controls'**
  String get signInIdentityPasswordAndAccount;

  /// No description provided for @notifications2.
  ///
  /// In en, this message translates to:
  /// **'Notifications {value}'**
  String notifications2(Object value);

  /// No description provided for @notificationPermissionWasNotGranted.
  ///
  /// In en, this message translates to:
  /// **'Notification permission was not granted'**
  String get notificationPermissionWasNotGranted;

  /// No description provided for @notificationUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Notification update failed: {error}'**
  String notificationUpdateFailed(Object error);

  /// No description provided for @tooManyAttemptsWaitAMinute.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a minute and try again.'**
  String get tooManyAttemptsWaitAMinute;

  /// No description provided for @balePaymentsAreTurnedOffOn.
  ///
  /// In en, this message translates to:
  /// **'Bale payments are turned off on this server.'**
  String get balePaymentsAreTurnedOffOn;

  /// No description provided for @couldNotStartThePaymentCheck.
  ///
  /// In en, this message translates to:
  /// **'Could not start the payment. Check your connection and try again.'**
  String get couldNotStartThePaymentCheck;

  /// No description provided for @couldNotOpenBaleCopyThe.
  ///
  /// In en, this message translates to:
  /// **'Could not open Bale. Copy the code and send it to the bot.'**
  String get couldNotOpenBaleCopyThe;

  /// No description provided for @buyCreditsWithBale.
  ///
  /// In en, this message translates to:
  /// **'Buy credits with Bale'**
  String get buyCreditsWithBale;

  /// No description provided for @payInBaleAndTheCredits.
  ///
  /// In en, this message translates to:
  /// **'Pay in Bale and the credits land in your wallet'**
  String get payInBaleAndTheCredits;

  /// No description provided for @chooseAPack.
  ///
  /// In en, this message translates to:
  /// **'Choose a pack'**
  String get chooseAPack;

  /// No description provided for @creditsToman.
  ///
  /// In en, this message translates to:
  /// **'{groupDigits} credits · {groupDigits2} toman'**
  String creditsToman(Object groupDigits, Object groupDigits2);

  /// No description provided for @yourCode.
  ///
  /// In en, this message translates to:
  /// **'Your code'**
  String get yourCode;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @openBaleAgain.
  ///
  /// In en, this message translates to:
  /// **'Open Bale again'**
  String get openBaleAgain;

  /// No description provided for @openBale.
  ///
  /// In en, this message translates to:
  /// **'Open Bale'**
  String get openBale;

  /// No description provided for @link2.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get link2;

  /// No description provided for @copyBotLink.
  ///
  /// In en, this message translates to:
  /// **'Copy bot link'**
  String get copyBotLink;

  /// No description provided for @startAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get startAgain;

  /// No description provided for @youCanCloseThisOnceBale.
  ///
  /// In en, this message translates to:
  /// **'You can close this: once Bale confirms the payment the credits are added to your wallet on their own.'**
  String get youCanCloseThisOnceBale;

  /// No description provided for @howPeopleSeeYouAcrossBuddy.
  ///
  /// In en, this message translates to:
  /// **'How people see you across Buddy.'**
  String get howPeopleSeeYouAcrossBuddy;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @whatYouDoAndWhatYou.
  ///
  /// In en, this message translates to:
  /// **'What you do and what you are good at'**
  String get whatYouDoAndWhatYou;

  /// No description provided for @availableForHire.
  ///
  /// In en, this message translates to:
  /// **'Available for hire'**
  String get availableForHire;

  /// No description provided for @listYourselfInTheTalentDirectory.
  ///
  /// In en, this message translates to:
  /// **'List yourself in the talent directory once an operator approves you.'**
  String get listYourselfInTheTalentDirectory;

  /// No description provided for @hourlyRate.
  ///
  /// In en, this message translates to:
  /// **'Hourly rate'**
  String get hourlyRate;

  /// No description provided for @discussWithEachClient.
  ///
  /// In en, this message translates to:
  /// **'Discuss with each client'**
  String get discussWithEachClient;

  /// No description provided for @anHour2.
  ///
  /// In en, this message translates to:
  /// **'≈ {formatLedgerUsd} an hour'**
  String anHour2(Object formatLedgerUsd);

  /// No description provided for @negotiable.
  ///
  /// In en, this message translates to:
  /// **'Negotiable'**
  String get negotiable;

  /// No description provided for @creditsH.
  ///
  /// In en, this message translates to:
  /// **'{compactDecimal} credits / h'**
  String creditsH(Object compactDecimal);

  /// No description provided for @yourUsernameIsYourPublicHandle.
  ///
  /// In en, this message translates to:
  /// **'Your username is your public @handle. A new email needs verifying again.'**
  String get yourUsernameIsYourPublicHandle;

  /// No description provided for @lettersNumbersDotsDashesAndUnderscores.
  ///
  /// In en, this message translates to:
  /// **'Letters, numbers, dots, dashes and underscores'**
  String get lettersNumbersDotsDashesAndUnderscores;

  /// No description provided for @otherDevicesStaySignedInUntil.
  ///
  /// In en, this message translates to:
  /// **'Other devices stay signed in until their session expires.'**
  String get otherDevicesStaySignedInUntil;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @enterYourCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password'**
  String get enterYourCurrentPassword;

  /// No description provided for @requiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredLabel;

  /// No description provided for @requestAPayout.
  ///
  /// In en, this message translates to:
  /// **'Request a payout'**
  String get requestAPayout;

  /// No description provided for @theAmountIsReservedUntilAn.
  ///
  /// In en, this message translates to:
  /// **'The amount is reserved until an operator pays it or returns it to your wallet.'**
  String get theAmountIsReservedUntilAn;

  /// No description provided for @requestCredits.
  ///
  /// In en, this message translates to:
  /// **'Request {compactDecimal} credits'**
  String requestCredits(Object compactDecimal);

  /// No description provided for @creditsAvailable2.
  ///
  /// In en, this message translates to:
  /// **'{compactDecimal} credits available · ≈ {formatLedgerUsd}'**
  String creditsAvailable2(Object compactDecimal, Object formatLedgerUsd);

  /// No description provided for @payMeBy.
  ///
  /// In en, this message translates to:
  /// **'Pay me by'**
  String get payMeBy;

  /// No description provided for @bank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get bank;

  /// No description provided for @crypto.
  ///
  /// In en, this message translates to:
  /// **'Crypto'**
  String get crypto;

  /// No description provided for @accountHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder'**
  String get accountHolder;

  /// No description provided for @enterAValidIban.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid IBAN'**
  String get enterAValidIban;

  /// No description provided for @de89370400440532013000.
  ///
  /// In en, this message translates to:
  /// **'DE89 3704 0044 0532 0130 00'**
  String get de89370400440532013000;

  /// No description provided for @swiftBicOptional.
  ///
  /// In en, this message translates to:
  /// **'SWIFT / BIC (optional)'**
  String get swiftBicOptional;

  /// No description provided for @enterYourPaypalEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your PayPal email'**
  String get enterYourPaypalEmail;

  /// No description provided for @paypalEmail.
  ///
  /// In en, this message translates to:
  /// **'PayPal email'**
  String get paypalEmail;

  /// No description provided for @network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get network;

  /// No description provided for @base.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get base;

  /// No description provided for @solana.
  ///
  /// In en, this message translates to:
  /// **'Solana'**
  String get solana;

  /// No description provided for @bitcoin.
  ///
  /// In en, this message translates to:
  /// **'Bitcoin'**
  String get bitcoin;

  /// No description provided for @walletAddress.
  ///
  /// In en, this message translates to:
  /// **'Wallet address'**
  String get walletAddress;

  /// No description provided for @closeTalentRequests.
  ///
  /// In en, this message translates to:
  /// **'Close talent requests'**
  String get closeTalentRequests;

  /// No description provided for @development.
  ///
  /// In en, this message translates to:
  /// **'Development'**
  String get development;

  /// No description provided for @design.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get design;

  /// No description provided for @marketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get marketing;

  /// No description provided for @community.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get community;

  /// No description provided for @research.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get research;

  /// No description provided for @postedHiringPartnersCanNowSee.
  ///
  /// In en, this message translates to:
  /// **'Posted. Hiring partners can now see it.'**
  String get postedHiringPartnersCanNowSee;

  /// No description provided for @deleteThisRequest.
  ///
  /// In en, this message translates to:
  /// **'Delete this request?'**
  String get deleteThisRequest;

  /// No description provided for @isRemovedForGood.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is removed for good.'**
  String isRemovedForGood(Object title);

  /// No description provided for @hireTalent.
  ///
  /// In en, this message translates to:
  /// **'Hire talent'**
  String get hireTalent;

  /// No description provided for @postAJobHiringPartnersRead.
  ///
  /// In en, this message translates to:
  /// **'Post a job; hiring partners read the open ones'**
  String get postAJobHiringPartnersRead;

  /// No description provided for @newRequest.
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get newRequest;

  /// No description provided for @couldNotLoadRequests.
  ///
  /// In en, this message translates to:
  /// **'Could not load requests: {error}'**
  String couldNotLoadRequests(Object error);

  /// No description provided for @noRequestsYet2.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get noRequestsYet2;

  /// No description provided for @describeTheWorkYouNeedHiring.
  ///
  /// In en, this message translates to:
  /// **'Describe the work you need: hiring partners see it and contact you.'**
  String get describeTheWorkYouNeedHiring;

  /// No description provided for @requestOptions.
  ///
  /// In en, this message translates to:
  /// **'Request options'**
  String get requestOptions;

  /// No description provided for @takenDownByAdmins.
  ///
  /// In en, this message translates to:
  /// **'Taken down by admins'**
  String get takenDownByAdmins;

  /// No description provided for @partnersNoLongerSeeThisRequest.
  ///
  /// In en, this message translates to:
  /// **'Partners no longer see this request.'**
  String get partnersNoLongerSeeThisRequest;

  /// No description provided for @describeTheWorkIn50To.
  ///
  /// In en, this message translates to:
  /// **'Describe the work in 50 to 5,000 characters ({description} so far).'**
  String describeTheWorkIn50To(Object description);

  /// No description provided for @enterABudgetInUsDollars.
  ///
  /// In en, this message translates to:
  /// **'Enter a budget in US dollars, up to \$1,000,000.'**
  String get enterABudgetInUsDollars;

  /// No description provided for @nameTheCompanyOrProject2.
  ///
  /// In en, this message translates to:
  /// **'Name the company or project (2 to 80 characters).'**
  String get nameTheCompanyOrProject2;

  /// No description provided for @newRequestForTalent.
  ///
  /// In en, this message translates to:
  /// **'New request for talent'**
  String get newRequestForTalent;

  /// No description provided for @seniorFlutterDeveloperForASocial.
  ///
  /// In en, this message translates to:
  /// **'Senior Flutter developer for a social app'**
  String get seniorFlutterDeveloperForASocial;

  /// No description provided for @whatYouNeed.
  ///
  /// In en, this message translates to:
  /// **'What you need'**
  String get whatYouNeed;

  /// No description provided for @theWorkTheSkillsItTakes.
  ///
  /// In en, this message translates to:
  /// **'The work, the skills it takes and how you will work together (at least 50 characters).'**
  String get theWorkTheSkillsItTakes;

  /// No description provided for @inUsDollars.
  ///
  /// In en, this message translates to:
  /// **'In US dollars'**
  String get inUsDollars;

  /// No description provided for @companyOrProject.
  ///
  /// In en, this message translates to:
  /// **'Company or project'**
  String get companyOrProject;

  /// No description provided for @timelineOptional.
  ///
  /// In en, this message translates to:
  /// **'Timeline (optional)'**
  String get timelineOptional;

  /// No description provided for @skillsOptional.
  ///
  /// In en, this message translates to:
  /// **'Skills (optional)'**
  String get skillsOptional;

  /// No description provided for @flutterGoPostgres.
  ///
  /// In en, this message translates to:
  /// **'Flutter, Go, Postgres'**
  String get flutterGoPostgres;

  /// No description provided for @separatedByCommasUpTo10.
  ///
  /// In en, this message translates to:
  /// **'Separated by commas, up to 10.'**
  String get separatedByCommasUpTo10;

  /// No description provided for @yourNameAndEmailAreShared.
  ///
  /// In en, this message translates to:
  /// **'Your name and email are shared with hiring partners so they can contact you. The project you post from is not.'**
  String get yourNameAndEmailAreShared;

  /// No description provided for @postRequest.
  ///
  /// In en, this message translates to:
  /// **'Post request'**
  String get postRequest;

  /// No description provided for @thisVideoCannotBePlayedHere.
  ///
  /// In en, this message translates to:
  /// **'This video cannot be played here.'**
  String get thisVideoCannotBePlayedHere;

  /// No description provided for @thisAudioCannotBePlayedHere.
  ///
  /// In en, this message translates to:
  /// **'This audio cannot be played here.'**
  String get thisAudioCannotBePlayedHere;

  /// No description provided for @discardYourChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardYourChanges;

  /// No description provided for @hasChangesThatAreNotSaved.
  ///
  /// In en, this message translates to:
  /// **'{name} has changes that are not saved.'**
  String hasChangesThatAreNotSaved(Object name);

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @couldNotOpen3.
  ///
  /// In en, this message translates to:
  /// **'Could not open {name}'**
  String couldNotOpen3(Object name);

  /// No description provided for @unsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get unsaved;

  /// No description provided for @stopEditing.
  ///
  /// In en, this message translates to:
  /// **'Stop editing'**
  String get stopEditing;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @copied2.
  ///
  /// In en, this message translates to:
  /// **'Copied {name}'**
  String copied2(Object name);

  /// No description provided for @thisPictureCouldNotBeDrawn.
  ///
  /// In en, this message translates to:
  /// **'This picture could not be drawn.'**
  String get thisPictureCouldNotBeDrawn;

  /// No description provided for @thisPictureCouldNotBeShown.
  ///
  /// In en, this message translates to:
  /// **'This picture could not be shown'**
  String get thisPictureCouldNotBeShown;

  /// No description provided for @cannotShow.
  ///
  /// In en, this message translates to:
  /// **'Cannot show {name}'**
  String cannotShow(Object name);

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @fit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get fit;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @thisPdfCouldNotBeOpened.
  ///
  /// In en, this message translates to:
  /// **'This PDF could not be opened'**
  String get thisPdfCouldNotBeOpened;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @theQuickBrownFoxJumpsOver.
  ///
  /// In en, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog 0123456789'**
  String get theQuickBrownFoxJumpsOver;

  /// No description provided for @abcdefghijklmnopqrstuvwxyzAbcdefghijklmnopqr.
  ///
  /// In en, this message translates to:
  /// **'ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz\n!@#\$%^&*()[]\'{\'\'}\'<>?'**
  String get abcdefghijklmnopqrstuvwxyzAbcdefghijklmnopqr;

  /// No description provided for @wakeTheComputer.
  ///
  /// In en, this message translates to:
  /// **'Wake the computer?'**
  String get wakeTheComputer;

  /// No description provided for @theComputerIsAsleepOtherChanges.
  ///
  /// In en, this message translates to:
  /// **'{message} The computer is asleep; other changes to its files do not need it.'**
  String theComputerIsAsleepOtherChanges(Object message);

  /// No description provided for @wakeAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Wake and continue'**
  String get wakeAndContinue;

  /// No description provided for @giveItAName2.
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get giveItAName2;

  /// No description provided for @aNameCannotContainASlash.
  ///
  /// In en, this message translates to:
  /// **'A name cannot contain a slash.'**
  String get aNameCannotContainASlash;

  /// No description provided for @thatNameIsReserved.
  ///
  /// In en, this message translates to:
  /// **'That name is reserved.'**
  String get thatNameIsReserved;

  /// No description provided for @theFolderAndEverythingInIt.
  ///
  /// In en, this message translates to:
  /// **'The folder and everything in it are deleted for everyone in this space.'**
  String get theFolderAndEverythingInIt;

  /// No description provided for @theFileIsDeletedForEveryone.
  ///
  /// In en, this message translates to:
  /// **'The file is deleted for everyone in this space.'**
  String get theFileIsDeletedForEveryone;

  /// No description provided for @newFile.
  ///
  /// In en, this message translates to:
  /// **'New file'**
  String get newFile;

  /// No description provided for @isAlreadyThere.
  ///
  /// In en, this message translates to:
  /// **'{name} is already there.'**
  String isAlreadyThere(Object name);

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @isTooLargeToUploadHere.
  ///
  /// In en, this message translates to:
  /// **'{name} is too large to upload here.'**
  String isTooLargeToUploadHere(Object name);

  /// No description provided for @uploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get uploaded;

  /// No description provided for @uploadedFiles.
  ///
  /// In en, this message translates to:
  /// **'Uploaded {count} files'**
  String uploadedFiles(Object count);

  /// No description provided for @uploadFiles.
  ///
  /// In en, this message translates to:
  /// **'Upload files'**
  String get uploadFiles;

  /// No description provided for @emptyFolder.
  ///
  /// In en, this message translates to:
  /// **'Empty folder'**
  String get emptyFolder;

  /// No description provided for @newLabel2.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newLabel2;

  /// No description provided for @collapseFolders.
  ///
  /// In en, this message translates to:
  /// **'Collapse folders'**
  String get collapseFolders;

  /// No description provided for @refreshFiles.
  ///
  /// In en, this message translates to:
  /// **'Refresh files'**
  String get refreshFiles;

  /// No description provided for @noFilesYetFilesAgentsAnd.
  ///
  /// In en, this message translates to:
  /// **'No files yet. Files agents and people make in the workspace show up here.'**
  String get noFilesYetFilesAgentsAnd;

  /// No description provided for @thisDocumentIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This document is empty.'**
  String get thisDocumentIsEmpty;

  /// No description provided for @thisSpreadsheetHasNoSheets.
  ///
  /// In en, this message translates to:
  /// **'This spreadsheet has no sheets.'**
  String get thisSpreadsheetHasNoSheets;

  /// No description provided for @thisSheetIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This sheet is empty.'**
  String get thisSheetIsEmpty;

  /// No description provided for @firstOfRows.
  ///
  /// In en, this message translates to:
  /// **'First {maxRows} of {count} rows'**
  String firstOfRows(Object maxRows, Object count);

  /// No description provided for @thisPresentationHasNoSlides.
  ///
  /// In en, this message translates to:
  /// **'This presentation has no slides.'**
  String get thisPresentationHasNoSlides;

  /// No description provided for @slide.
  ///
  /// In en, this message translates to:
  /// **'Slide {value}'**
  String slide(Object value);

  /// No description provided for @entriesInThisArchive.
  ///
  /// In en, this message translates to:
  /// **'{count} entries in this archive'**
  String entriesInThisArchive(Object count);

  /// No description provided for @thisFileIsNotAReadable.
  ///
  /// In en, this message translates to:
  /// **'This file is not a readable document.'**
  String get thisFileIsNotAReadable;

  /// No description provided for @thisDocumentHasNo.
  ///
  /// In en, this message translates to:
  /// **'This document has no {name}.'**
  String thisDocumentHasNo(Object name);

  /// No description provided for @worksheetsSheetXml.
  ///
  /// In en, this message translates to:
  /// **'worksheets/sheet{value}.xml'**
  String worksheetsSheetXml(Object value);

  /// No description provided for @thisArchiveCannotBeListedHere.
  ///
  /// In en, this message translates to:
  /// **'This archive cannot be listed here.'**
  String get thisArchiveCannotBeListedHere;

  /// No description provided for @thisArchiveCouldNotBeRead.
  ///
  /// In en, this message translates to:
  /// **'This archive could not be read.'**
  String get thisArchiveCouldNotBeRead;

  /// No description provided for @global.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get global;

  /// No description provided for @localCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Local cache cleared'**
  String get localCacheCleared;

  /// No description provided for @clearLocalCache.
  ///
  /// In en, this message translates to:
  /// **'Clear local cache?'**
  String get clearLocalCache;

  /// No description provided for @savedDraftsAndCachedDataOn.
  ///
  /// In en, this message translates to:
  /// **'Saved drafts and cached data on this device are removed. You stay signed in.'**
  String get savedDraftsAndCachedDataOn;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @small.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get small;

  /// No description provided for @defaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultLabel;

  /// No description provided for @large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// No description provided for @largest.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get largest;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Account & sign-in'**
  String get accountSignIn;

  /// No description provided for @emailPasswordAndIdentity.
  ///
  /// In en, this message translates to:
  /// **'Email, password and identity'**
  String get emailPasswordAndIdentity;

  /// No description provided for @nameBioAndLinks.
  ///
  /// In en, this message translates to:
  /// **'Name, bio and links'**
  String get nameBioAndLinks;

  /// No description provided for @balanceAndPayments.
  ///
  /// In en, this message translates to:
  /// **'Balance and payments'**
  String get balanceAndPayments;

  /// No description provided for @personalise.
  ///
  /// In en, this message translates to:
  /// **'Personalise'**
  String get personalise;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @quietHoursOff.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours off'**
  String get quietHoursOff;

  /// No description provided for @quiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet {quietHours}'**
  String quiet(Object quietHours);

  /// No description provided for @agentsActions.
  ///
  /// In en, this message translates to:
  /// **'Agents & actions'**
  String get agentsActions;

  /// No description provided for @confirmationsCurrencyLimits.
  ///
  /// In en, this message translates to:
  /// **'Confirmations, currency, limits'**
  String get confirmationsCurrencyLimits;

  /// No description provided for @approvals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get approvals;

  /// No description provided for @pendingPermissionRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending permission requests'**
  String get pendingPermissionRequests;

  /// No description provided for @connections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get connections;

  /// No description provided for @servicesAppsAndWallets.
  ///
  /// In en, this message translates to:
  /// **'Services, apps and wallets'**
  String get servicesAppsAndWallets;

  /// No description provided for @whatsappTelegramSignalAndMore.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp, Telegram, Signal and more'**
  String get whatsappTelegramSignalAndMore;

  /// No description provided for @setup.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get setup;

  /// No description provided for @finishGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Finish getting started'**
  String get finishGettingStarted;

  /// No description provided for @privacyData.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get privacyData;

  /// No description provided for @privacySecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy & security'**
  String get privacySecurity;

  /// No description provided for @visibilityBiometricsAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Visibility, biometrics, analytics'**
  String get visibilityBiometricsAnalytics;

  /// No description provided for @whereYouAreSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Where you are signed in'**
  String get whereYouAreSignedIn;

  /// No description provided for @storageData.
  ///
  /// In en, this message translates to:
  /// **'Storage & data'**
  String get storageData;

  /// No description provided for @cacheMedia.
  ///
  /// In en, this message translates to:
  /// **'Cache {cacheSize} · {mediaQuality} media'**
  String cacheMedia(Object cacheSize, Object mediaQuality);

  /// No description provided for @aboutBuddy.
  ///
  /// In en, this message translates to:
  /// **'About Buddy'**
  String get aboutBuddy;

  /// No description provided for @pricingAndHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'Pricing and how it works'**
  String get pricingAndHowItWorks;

  /// No description provided for @peopleRoomsMoneyAndTheNode.
  ///
  /// In en, this message translates to:
  /// **'People, rooms, money and the node'**
  String get peopleRoomsMoneyAndTheNode;

  /// No description provided for @signInToManageYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your account.'**
  String get signInToManageYourAccount;

  /// No description provided for @mode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mode;

  /// No description provided for @themePack.
  ///
  /// In en, this message translates to:
  /// **'Theme pack'**
  String get themePack;

  /// No description provided for @browseThemesInStore.
  ///
  /// In en, this message translates to:
  /// **'Browse themes in Store'**
  String get browseThemesInStore;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @theQuickBrownFoxJumpsOver2.
  ///
  /// In en, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog.'**
  String get theQuickBrownFoxJumpsOver2;

  /// No description provided for @motionNumbers.
  ///
  /// In en, this message translates to:
  /// **'Motion & numbers'**
  String get motionNumbers;

  /// No description provided for @reduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reduceMotion;

  /// No description provided for @useSimplerInterfaceTransitions.
  ///
  /// In en, this message translates to:
  /// **'Use simpler interface transitions'**
  String get useSimplerInterfaceTransitions;

  /// No description provided for @compactNumbers.
  ///
  /// In en, this message translates to:
  /// **'Compact numbers'**
  String get compactNumbers;

  /// No description provided for @show12kInsteadOf1.
  ///
  /// In en, this message translates to:
  /// **'Show 1.2K instead of 1,200'**
  String get show12kInsteadOf1;

  /// No description provided for @connectedApps.
  ///
  /// In en, this message translates to:
  /// **'Connected apps'**
  String get connectedApps;

  /// No description provided for @safety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get safety;

  /// No description provided for @agentsAlwaysAskFirstWhenA.
  ///
  /// In en, this message translates to:
  /// **'Agents always ask first when a rule here says so.'**
  String get agentsAlwaysAskFirstWhenA;

  /// No description provided for @confirmSensitiveActions.
  ///
  /// In en, this message translates to:
  /// **'Confirm sensitive actions'**
  String get confirmSensitiveActions;

  /// No description provided for @askBeforeAnAgentTakesA.
  ///
  /// In en, this message translates to:
  /// **'Ask before an agent takes a sensitive action'**
  String get askBeforeAnAgentTakesA;

  /// No description provided for @approveNewPermissions.
  ///
  /// In en, this message translates to:
  /// **'Approve new permissions'**
  String get approveNewPermissions;

  /// No description provided for @askBeforeAnAgentGetsA.
  ///
  /// In en, this message translates to:
  /// **'Ask before an agent gets a new capability'**
  String get askBeforeAnAgentGetsA;

  /// No description provided for @defaults.
  ///
  /// In en, this message translates to:
  /// **'Defaults'**
  String get defaults;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @usd.
  ///
  /// In en, this message translates to:
  /// **'USD \$'**
  String get usd;

  /// No description provided for @eur.
  ///
  /// In en, this message translates to:
  /// **'EUR €'**
  String get eur;

  /// No description provided for @gbp.
  ///
  /// In en, this message translates to:
  /// **'GBP £'**
  String get gbp;

  /// No description provided for @jpy.
  ///
  /// In en, this message translates to:
  /// **'JPY ¥'**
  String get jpy;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @unitedStates.
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get unitedStates;

  /// No description provided for @europe.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get europe;

  /// No description provided for @asia.
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get asia;

  /// No description provided for @limits.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get limits;

  /// No description provided for @agentLimits.
  ///
  /// In en, this message translates to:
  /// **'Agent limits'**
  String get agentLimits;

  /// No description provided for @spendingCapsAndAllowedActionDefaults.
  ///
  /// In en, this message translates to:
  /// **'Spending caps and allowed action defaults'**
  String get spendingCapsAndAllowedActionDefaults;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @agentAndWorkspaceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Agent and workspace alerts'**
  String get agentAndWorkspaceAlerts;

  /// No description provided for @updatesFromAgentsAndSharedWorkspaces.
  ///
  /// In en, this message translates to:
  /// **'Updates from agents and shared workspaces'**
  String get updatesFromAgentsAndSharedWorkspaces;

  /// No description provided for @socialAndRoomActivity.
  ///
  /// In en, this message translates to:
  /// **'Social and room activity'**
  String get socialAndRoomActivity;

  /// No description provided for @repliesMentionsAndRoomMessages.
  ///
  /// In en, this message translates to:
  /// **'Replies, mentions and room messages'**
  String get repliesMentionsAndRoomMessages;

  /// No description provided for @doNotDisturb.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb'**
  String get doNotDisturb;

  /// No description provided for @noNotificationsDuringTheseHours.
  ///
  /// In en, this message translates to:
  /// **'No notifications during these hours.'**
  String get noNotificationsDuringTheseHours;

  /// No description provided for @quietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get quietHours;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @biometricUnlock.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock'**
  String get biometricUnlock;

  /// No description provided for @useFingerprintOrFaceToOpen.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face to open Buddy'**
  String get useFingerprintOrFaceToOpen;

  /// No description provided for @passkeysAndTwoFactor.
  ///
  /// In en, this message translates to:
  /// **'Passkeys and two-factor'**
  String get passkeysAndTwoFactor;

  /// No description provided for @yourData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get yourData;

  /// No description provided for @shareAnonymousAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous analytics'**
  String get shareAnonymousAnalytics;

  /// No description provided for @helpsImproveBuddyNeverIncludesYour.
  ///
  /// In en, this message translates to:
  /// **'Helps improve Buddy. Never includes your content'**
  String get helpsImproveBuddyNeverIncludesYour;

  /// No description provided for @exportYourData.
  ///
  /// In en, this message translates to:
  /// **'Export your data'**
  String get exportYourData;

  /// No description provided for @appliesToPhotosAndVideosYou.
  ///
  /// In en, this message translates to:
  /// **'Applies to photos and videos you upload.'**
  String get appliesToPhotosAndVideosYou;

  /// No description provided for @uploadQuality.
  ///
  /// In en, this message translates to:
  /// **'Upload quality'**
  String get uploadQuality;

  /// No description provided for @balancesQualityAndDataUse.
  ///
  /// In en, this message translates to:
  /// **'Balances quality and data use'**
  String get balancesQualityAndDataUse;

  /// No description provided for @fullSizeUsesTheMostData.
  ///
  /// In en, this message translates to:
  /// **'Full size, uses the most data'**
  String get fullSizeUsesTheMostData;

  /// No description provided for @dataSaver.
  ///
  /// In en, this message translates to:
  /// **'Data saver'**
  String get dataSaver;

  /// No description provided for @smallerFilesFasterUploads.
  ///
  /// In en, this message translates to:
  /// **'Smaller files, faster uploads'**
  String get smallerFilesFasterUploads;

  /// No description provided for @onThisDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get onThisDevice;

  /// No description provided for @clearsSavedDraftsAndCachedData.
  ///
  /// In en, this message translates to:
  /// **'Clears saved drafts and cached data. You stay signed in.'**
  String get clearsSavedDraftsAndCachedData;

  /// No description provided for @clearLocalCache2.
  ///
  /// In en, this message translates to:
  /// **'Clear local cache'**
  String get clearLocalCache2;

  /// No description provided for @uses.
  ///
  /// In en, this message translates to:
  /// **'Uses {cacheSize}'**
  String uses(Object cacheSize);

  /// No description provided for @pricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get pricing;

  /// No description provided for @howItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get howItWorks;

  /// No description provided for @peopleRoomsMoneyAndTheNode2.
  ///
  /// In en, this message translates to:
  /// **'People, rooms, money and the node.'**
  String get peopleRoomsMoneyAndTheNode2;

  /// No description provided for @openAdminConsole.
  ///
  /// In en, this message translates to:
  /// **'Open admin console'**
  String get openAdminConsole;

  /// No description provided for @soon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get soon;

  /// No description provided for @couldnTUpdateDevices.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update devices: {e}'**
  String couldnTUpdateDevices(Object e);

  /// No description provided for @signOut2.
  ///
  /// In en, this message translates to:
  /// **'Sign out “{title}”?'**
  String signOut2(Object title);

  /// No description provided for @thatDeviceWillNeedToSign.
  ///
  /// In en, this message translates to:
  /// **'That device will need to sign in again.'**
  String get thatDeviceWillNeedToSign;

  /// No description provided for @signOutEveryOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'Sign out every other device?'**
  String get signOutEveryOtherDevice;

  /// No description provided for @thisDeviceStaysSignedInThe.
  ///
  /// In en, this message translates to:
  /// **'This device stays signed in. The others will need your password again.'**
  String get thisDeviceStaysSignedInThe;

  /// No description provided for @signOutOthers.
  ///
  /// In en, this message translates to:
  /// **'Sign out others'**
  String get signOutOthers;

  /// No description provided for @signedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get signedIn;

  /// No description provided for @signedIn2.
  ///
  /// In en, this message translates to:
  /// **'Signed in ({count})'**
  String signedIn2(Object count);

  /// No description provided for @eachDeviceHasItsOwnKey.
  ///
  /// In en, this message translates to:
  /// **'Each device has its own key. Signing one out does not affect the others.'**
  String get eachDeviceHasItsOwnKey;

  /// No description provided for @noActiveSessions.
  ///
  /// In en, this message translates to:
  /// **'No active sessions'**
  String get noActiveSessions;

  /// No description provided for @signInOnAPhoneOr.
  ///
  /// In en, this message translates to:
  /// **'Sign in on a phone or browser and it will show up here.'**
  String get signInOnAPhoneOr;

  /// No description provided for @signOutOtherDevices.
  ///
  /// In en, this message translates to:
  /// **'Sign out other devices'**
  String get signOutOtherDevices;

  /// No description provided for @keepOnlyThisDeviceSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Keep only this device signed in'**
  String get keepOnlyThisDeviceSignedIn;

  /// No description provided for @everyPlaceThisAccountIsSigned.
  ///
  /// In en, this message translates to:
  /// **'Every place this account is signed in. Each device has its own key and look.'**
  String get everyPlaceThisAccountIsSigned;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// No description provided for @contactsOnly.
  ///
  /// In en, this message translates to:
  /// **'Contacts only'**
  String get contactsOnly;

  /// No description provided for @nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get nobody;

  /// No description provided for @couldNotSave2.
  ///
  /// In en, this message translates to:
  /// **'Could not save: {e}'**
  String couldNotSave2(Object e);

  /// No description provided for @whoCanReachYou.
  ///
  /// In en, this message translates to:
  /// **'Who can reach you'**
  String get whoCanReachYou;

  /// No description provided for @appliesToEveryoneWhoIsNot.
  ///
  /// In en, this message translates to:
  /// **'Applies to everyone who is not already in your contacts.'**
  String get appliesToEveryoneWhoIsNot;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @whoMayReachYou.
  ///
  /// In en, this message translates to:
  /// **'Who may reach you'**
  String get whoMayReachYou;

  /// No description provided for @muteAChatOrRoomFrom.
  ///
  /// In en, this message translates to:
  /// **'Mute a chat or room from its menu to silence its push alerts.'**
  String get muteAChatOrRoomFrom;

  /// No description provided for @roomsAndChatsAreMutedUnmute.
  ///
  /// In en, this message translates to:
  /// **'{mutedSpaces} rooms and {mutedPeers} chats are muted. Unmute them from each chat’s menu.'**
  String roomsAndChatsAreMutedUnmute(Object mutedSpaces, Object mutedPeers);

  /// No description provided for @mutedChatsAndRooms.
  ///
  /// In en, this message translates to:
  /// **'Muted chats and rooms'**
  String get mutedChatsAndRooms;

  /// No description provided for @muteAChatOrRoomFrom2.
  ///
  /// In en, this message translates to:
  /// **'Mute a chat or room from its menu. Muted threads stay quiet for push only.'**
  String get muteAChatOrRoomFrom2;

  /// No description provided for @whatBuddyMayAlertYouAbout.
  ///
  /// In en, this message translates to:
  /// **'What Buddy may alert you about'**
  String get whatBuddyMayAlertYouAbout;

  /// No description provided for @window.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get window;

  /// No description provided for @closeWidgetsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Close widgets library'**
  String get closeWidgetsLibrary;

  /// No description provided for @couldNotLoadWorkspaces.
  ///
  /// In en, this message translates to:
  /// **'Could not load workspaces'**
  String get couldNotLoadWorkspaces;

  /// No description provided for @pinnedWidgetsAndWindowsFromEvery.
  ///
  /// In en, this message translates to:
  /// **'Pinned widgets and windows from every workspace vault'**
  String get pinnedWidgetsAndWindowsFromEvery;

  /// No description provided for @noWorkspacesYet.
  ///
  /// In en, this message translates to:
  /// **'No workspaces yet'**
  String get noWorkspacesYet;

  /// No description provided for @joinOrCreateAWorkspaceTo.
  ///
  /// In en, this message translates to:
  /// **'Join or create a workspace to pin widgets and windows.'**
  String get joinOrCreateAWorkspaceTo;

  /// No description provided for @loadingPinnedWindows.
  ///
  /// In en, this message translates to:
  /// **'Loading pinned windows…'**
  String get loadingPinnedWindows;

  /// No description provided for @nothingPinnedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing pinned yet'**
  String get nothingPinnedYet;

  /// No description provided for @lookingThrough.
  ///
  /// In en, this message translates to:
  /// **'Looking through {name}…'**
  String lookingThrough(Object name);

  /// No description provided for @pinAWindowFromADesk.
  ///
  /// In en, this message translates to:
  /// **'Pin a window from a desk in {name} to keep it here.'**
  String pinAWindowFromADesk(Object name);

  /// No description provided for @pinnedIn.
  ///
  /// In en, this message translates to:
  /// **'{count} pinned in {name}'**
  String pinnedIn(Object count, Object name);

  /// No description provided for @openWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open workspace'**
  String get openWorkspace;

  /// No description provided for @deskUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Desk unavailable'**
  String get deskUnavailable;

  /// No description provided for @only.
  ///
  /// In en, this message translates to:
  /// **'Only {name}'**
  String only(Object name);

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// No description provided for @arrowLabel.
  ///
  /// In en, this message translates to:
  /// **'Arrow label'**
  String get arrowLabel;

  /// No description provided for @whatTheArrowMeans.
  ///
  /// In en, this message translates to:
  /// **'What the arrow means'**
  String get whatTheArrowMeans;

  /// No description provided for @undoCtrlZ.
  ///
  /// In en, this message translates to:
  /// **'Undo (Ctrl+Z)'**
  String get undoCtrlZ;

  /// No description provided for @redoCtrlShiftZ.
  ///
  /// In en, this message translates to:
  /// **'Redo (Ctrl+Shift+Z)'**
  String get redoCtrlShiftZ;

  /// No description provided for @resetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get resetZoom;

  /// No description provided for @showEverything.
  ///
  /// In en, this message translates to:
  /// **'Show everything'**
  String get showEverything;

  /// No description provided for @newOutOfViewShow.
  ///
  /// In en, this message translates to:
  /// **'New, out of view · Show'**
  String get newOutOfViewShow;

  /// No description provided for @newOnTheBoardOutOf.
  ///
  /// In en, this message translates to:
  /// **'New on the board, out of view · Show'**
  String get newOnTheBoardOutOf;

  /// No description provided for @appsOnThisBoard.
  ///
  /// In en, this message translates to:
  /// **'Apps on this board'**
  String get appsOnThisBoard;

  /// No description provided for @noAppsYetAskAnAgent.
  ///
  /// In en, this message translates to:
  /// **'No apps yet — ask an agent, or open one from the library'**
  String get noAppsYetAskAnAgent;

  /// No description provided for @pinnedDesk.
  ///
  /// In en, this message translates to:
  /// **'Pinned desk'**
  String get pinnedDesk;

  /// No description provided for @openAppsShowUpHere.
  ///
  /// In en, this message translates to:
  /// **'Open apps show up here'**
  String get openAppsShowUpHere;

  /// No description provided for @showAllWindows.
  ///
  /// In en, this message translates to:
  /// **'Show all windows'**
  String get showAllWindows;

  /// No description provided for @n1Window.
  ///
  /// In en, this message translates to:
  /// **'1 window'**
  String get n1Window;

  /// No description provided for @showOnly.
  ///
  /// In en, this message translates to:
  /// **'Show only {name}'**
  String showOnly(Object name);

  /// No description provided for @close2.
  ///
  /// In en, this message translates to:
  /// **'Close {windows}'**
  String close2(Object windows);

  /// No description provided for @showAsWidgetGrid.
  ///
  /// In en, this message translates to:
  /// **'Show as widget grid'**
  String get showAsWidgetGrid;

  /// No description provided for @showAsWhiteboard.
  ///
  /// In en, this message translates to:
  /// **'Show as whiteboard'**
  String get showAsWhiteboard;

  /// No description provided for @thisIsNotAPageOf.
  ///
  /// In en, this message translates to:
  /// **'This is not a page of the space.'**
  String get thisIsNotAPageOf;

  /// No description provided for @couldNotOpenTheBrowser.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser.'**
  String get couldNotOpenTheBrowser;

  /// No description provided for @opensInYourBrowser.
  ///
  /// In en, this message translates to:
  /// **'Opens in your browser'**
  String get opensInYourBrowser;

  /// No description provided for @webPagesShowInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Web pages show in the app on the web, Android, iOS, macOS and Windows.'**
  String get webPagesShowInTheApp;

  /// No description provided for @openInTheBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in the browser'**
  String get openInTheBrowser;

  /// No description provided for @appOptions.
  ///
  /// In en, this message translates to:
  /// **'App options'**
  String get appOptions;

  /// No description provided for @appTapToOpenLongPress.
  ///
  /// In en, this message translates to:
  /// **'{label}, app. Tap to open, long-press to move.'**
  String appTapToOpenLongPress(Object label);

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// No description provided for @pinToThePinnedDesk.
  ///
  /// In en, this message translates to:
  /// **'Pin to the pinned desk'**
  String get pinToThePinnedDesk;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @squircle.
  ///
  /// In en, this message translates to:
  /// **'Squircle'**
  String get squircle;

  /// No description provided for @pill.
  ///
  /// In en, this message translates to:
  /// **'Pill'**
  String get pill;

  /// No description provided for @circle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get circle;

  /// No description provided for @leaf.
  ///
  /// In en, this message translates to:
  /// **'Leaf'**
  String get leaf;

  /// No description provided for @boardWidget.
  ///
  /// In en, this message translates to:
  /// **'Board widget'**
  String get boardWidget;

  /// No description provided for @shape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get shape;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pin;

  /// No description provided for @deleteWindow.
  ///
  /// In en, this message translates to:
  /// **'Delete window'**
  String get deleteWindow;

  /// No description provided for @windowsYouPinnedReadyToOpen.
  ///
  /// In en, this message translates to:
  /// **'Windows you pinned, ready to open again'**
  String get windowsYouPinnedReadyToOpen;

  /// No description provided for @pinAWindowFromItsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin a window from its title bar to keep it here.'**
  String get pinAWindowFromItsTitle;

  /// No description provided for @openOnDesk.
  ///
  /// In en, this message translates to:
  /// **'Open on desk'**
  String get openOnDesk;

  /// No description provided for @compactWidget.
  ///
  /// In en, this message translates to:
  /// **'Compact widget'**
  String get compactWidget;

  /// No description provided for @maximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximize;

  /// No description provided for @visualization.
  ///
  /// In en, this message translates to:
  /// **'Visualization'**
  String get visualization;

  /// No description provided for @agUiTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'AG-UI · tap to open'**
  String get agUiTapToOpen;

  /// No description provided for @emptyAgUiSurface.
  ///
  /// In en, this message translates to:
  /// **'Empty AG-UI surface'**
  String get emptyAgUiSurface;

  /// No description provided for @elpianReportTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Elpian report · tap to open'**
  String get elpianReportTapToOpen;

  /// No description provided for @webReportTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Web report · tap to open'**
  String get webReportTapToOpen;

  /// No description provided for @thisWebReportNeedsAWeb.
  ///
  /// In en, this message translates to:
  /// **'This web report needs a web view, which this device does not have.'**
  String get thisWebReportNeedsAWeb;

  /// No description provided for @noteCard.
  ///
  /// In en, this message translates to:
  /// **'Note card'**
  String get noteCard;

  /// No description provided for @arrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get arrow;

  /// No description provided for @pen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get pen;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @shape2.
  ///
  /// In en, this message translates to:
  /// **'Shape ({key})'**
  String shape2(Object key);

  /// No description provided for @colorForNewThings.
  ///
  /// In en, this message translates to:
  /// **'Color for new things'**
  String get colorForNewThings;

  /// No description provided for @addArrowhead.
  ///
  /// In en, this message translates to:
  /// **'Add arrowhead'**
  String get addArrowhead;

  /// No description provided for @noArrowhead.
  ///
  /// In en, this message translates to:
  /// **'No arrowhead'**
  String get noArrowhead;

  /// No description provided for @label.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get label;

  /// No description provided for @smallerText.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get smallerText;

  /// No description provided for @largerText.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get largerText;

  /// No description provided for @bringToFront.
  ///
  /// In en, this message translates to:
  /// **'Bring to front'**
  String get bringToFront;

  /// No description provided for @duplicateCtrlD.
  ///
  /// In en, this message translates to:
  /// **'Duplicate (Ctrl+D)'**
  String get duplicateCtrlD;

  /// No description provided for @thePageIsUnavailableItsServer.
  ///
  /// In en, this message translates to:
  /// **'The page is unavailable. Its server may have stopped or its access may have expired.'**
  String get thePageIsUnavailableItsServer;

  /// No description provided for @thePageCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'The page could not load ({value}).'**
  String thePageCouldNotLoad(Object value);

  /// No description provided for @allowTheMicrophoneForBuddyTo.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone for Buddy to dictate.'**
  String get allowTheMicrophoneForBuddyTo;

  /// No description provided for @dictate.
  ///
  /// In en, this message translates to:
  /// **'Dictate'**
  String get dictate;

  /// No description provided for @stopAndWriteItDown.
  ///
  /// In en, this message translates to:
  /// **'Stop and write it down'**
  String get stopAndWriteItDown;

  /// No description provided for @todaySBrief.
  ///
  /// In en, this message translates to:
  /// **'Today\'\'s brief'**
  String get todaySBrief;

  /// No description provided for @needYou.
  ///
  /// In en, this message translates to:
  /// **'{needsYou} need{value} you'**
  String needYou(Object needsYou, Object value);

  /// No description provided for @inMotion.
  ///
  /// In en, this message translates to:
  /// **'{working} in motion'**
  String inMotion(Object working);

  /// No description provided for @nothingWaitingTapForYourBoard.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting · tap for your board'**
  String get nothingWaitingTapForYourBoard;

  /// No description provided for @waitingOnYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting on you'**
  String get waitingOnYou;

  /// No description provided for @agentsAskBeforeTheySendPay.
  ///
  /// In en, this message translates to:
  /// **'Agents ask before they send, pay, sign or delete, or as your policy says.'**
  String get agentsAskBeforeTheySendPay;

  /// No description provided for @nothingIsWaiting.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting.'**
  String get nothingIsWaiting;

  /// No description provided for @alwaysAllowed.
  ///
  /// In en, this message translates to:
  /// **'Always allowed'**
  String get alwaysAllowed;

  /// No description provided for @whatYouLetAnAgentDo.
  ///
  /// In en, this message translates to:
  /// **'What you let an agent do without asking again, and where.'**
  String get whatYouLetAnAgentDo;

  /// No description provided for @noStandingGrants.
  ///
  /// In en, this message translates to:
  /// **'No standing grants.'**
  String get noStandingGrants;

  /// No description provided for @nothingIsWaiting2.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting'**
  String get nothingIsWaiting2;

  /// No description provided for @youAreAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up.'**
  String get youAreAllCaughtUp;

  /// No description provided for @noStandingGrants2.
  ///
  /// In en, this message translates to:
  /// **'No standing grants'**
  String get noStandingGrants2;

  /// No description provided for @theSecretIsShownOnlyNow.
  ///
  /// In en, this message translates to:
  /// **'The secret is shown only now.'**
  String get theSecretIsShownOnlyNow;

  /// No description provided for @everyMin.
  ///
  /// In en, this message translates to:
  /// **'every {interval_minutes} min'**
  String everyMin(Object interval_minutes);

  /// No description provided for @giveAnAgentAnAreaIt.
  ///
  /// In en, this message translates to:
  /// **'Give an agent an area it owns: when a service, an app, an API or the clock says so, it acts on your instruction, under the project\'\'s policy, and the outcome lands in your Tasks.'**
  String get giveAnAgentAnAreaIt;

  /// No description provided for @firedTimes.
  ///
  /// In en, this message translates to:
  /// **'Fired {value} times{value2}'**
  String firedTimes(Object value, Object value2);

  /// No description provided for @firedWithASampleEvent.
  ///
  /// In en, this message translates to:
  /// **'Fired with a sample event'**
  String get firedWithASampleEvent;

  /// No description provided for @test.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get test;

  /// No description provided for @newResponsibility.
  ///
  /// In en, this message translates to:
  /// **'New responsibility'**
  String get newResponsibility;

  /// No description provided for @addAnAppToThisProject.
  ///
  /// In en, this message translates to:
  /// **'Add an app to this project first.'**
  String get addAnAppToThisProject;

  /// No description provided for @whatTheAgentDoes.
  ///
  /// In en, this message translates to:
  /// **'What the agent does'**
  String get whatTheAgentDoes;

  /// No description provided for @gmailCalendarAndOtherAccounts.
  ///
  /// In en, this message translates to:
  /// **'Gmail, Calendar and other accounts'**
  String get gmailCalendarAndOtherAccounts;

  /// No description provided for @accountsAreAppsAddGoogleOr.
  ///
  /// In en, this message translates to:
  /// **'Accounts are apps: add Google (or another app) to a project from its Apps, and connect your own account there. Connecting Google adds it to your home project.'**
  String get accountsAreAppsAddGoogleOr;

  /// No description provided for @telegramSlackTeamsAndSms.
  ///
  /// In en, this message translates to:
  /// **'Telegram, Slack, Teams and SMS'**
  String get telegramSlackTeamsAndSms;

  /// No description provided for @talkToYourAgentsAnswerApprovals.
  ///
  /// In en, this message translates to:
  /// **'Talk to your agents, answer approvals and get your brief where you already are.'**
  String get talkToYourAgentsAnswerApprovals;

  /// No description provided for @noneSetUpOnThisNode.
  ///
  /// In en, this message translates to:
  /// **'None set up on this node: an administrator adds them under Admin → Channels.'**
  String get noneSetUpOnThisNode;

  /// No description provided for @sendMeBriefsAndFinishedTasks.
  ///
  /// In en, this message translates to:
  /// **'Send me briefs and finished tasks here'**
  String get sendMeBriefsAndFinishedTasks;

  /// No description provided for @unlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink {provider}'**
  String unlink(Object provider);

  /// No description provided for @linkAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Link an account'**
  String get linkAnAccount;

  /// No description provided for @noChannelsOnThisNode.
  ///
  /// In en, this message translates to:
  /// **'No channels on this node'**
  String get noChannelsOnThisNode;

  /// No description provided for @anAdministratorAddsThemUnderAdmin.
  ///
  /// In en, this message translates to:
  /// **'An administrator adds them under Admin → Channels.'**
  String get anAdministratorAddsThemUnderAdmin;

  /// No description provided for @unlink2.
  ///
  /// In en, this message translates to:
  /// **'Unlink {nameOf}'**
  String unlink2(Object nameOf);

  /// No description provided for @onItsOwn.
  ///
  /// In en, this message translates to:
  /// **'On its own'**
  String get onItsOwn;

  /// No description provided for @morningBrief.
  ///
  /// In en, this message translates to:
  /// **'Morning brief'**
  String get morningBrief;

  /// No description provided for @onceADayWhatNeedsYou.
  ///
  /// In en, this message translates to:
  /// **'Once a day: what needs you, today’s calendar and your tasks'**
  String get onceADayWhatNeedsYou;

  /// No description provided for @backgroundResearch.
  ///
  /// In en, this message translates to:
  /// **'Background research'**
  String get backgroundResearch;

  /// No description provided for @lookForThingsWorthDoingAnd.
  ///
  /// In en, this message translates to:
  /// **'Look for things worth doing and suggest them'**
  String get lookForThingsWorthDoingAnd;

  /// No description provided for @lookEvery.
  ///
  /// In en, this message translates to:
  /// **'Look every'**
  String get lookEvery;

  /// No description provided for @n3Hours.
  ///
  /// In en, this message translates to:
  /// **'3 hours'**
  String get n3Hours;

  /// No description provided for @n6Hours.
  ///
  /// In en, this message translates to:
  /// **'6 hours'**
  String get n6Hours;

  /// No description provided for @n12Hours.
  ///
  /// In en, this message translates to:
  /// **'12 hours'**
  String get n12Hours;

  /// No description provided for @onceADay.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get onceADay;

  /// No description provided for @sendThisToTheBuddyApp.
  ///
  /// In en, this message translates to:
  /// **'Send this to the Buddy app in {value} within {value2} minutes:'**
  String sendThisToTheBuddyApp(Object value, Object value2);

  /// No description provided for @orForTelegramOpenThisLink.
  ///
  /// In en, this message translates to:
  /// **'Or, for Telegram, open this link and press Start:'**
  String get orForTelegramOpenThisLink;

  /// No description provided for @whatYourAssistantDoesWhileYou2.
  ///
  /// In en, this message translates to:
  /// **'What your assistant does while you are away. It only reads: anything else waits for you.'**
  String get whatYourAssistantDoesWhileYou2;

  /// No description provided for @onceADayWhatNeedsYou2.
  ///
  /// In en, this message translates to:
  /// **'Once a day: what needs you, today\'\'s calendar and your tasks'**
  String get onceADayWhatNeedsYou2;

  /// No description provided for @everyHoursLookForThingsWorth.
  ///
  /// In en, this message translates to:
  /// **'Every {hours} hours, look for things worth doing and suggest them'**
  String everyHoursLookForThingsWorth(Object hours);

  /// No description provided for @lastLook.
  ///
  /// In en, this message translates to:
  /// **'Last look: {last_result}'**
  String lastLook(Object last_result);

  /// No description provided for @anAgentWantsToRunA.
  ///
  /// In en, this message translates to:
  /// **'An agent wants to run a command'**
  String get anAgentWantsToRunA;

  /// No description provided for @anAgentWantsToChangeA.
  ///
  /// In en, this message translates to:
  /// **'An agent wants to change a file'**
  String get anAgentWantsToChangeA;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @shareWithMyAgents.
  ///
  /// In en, this message translates to:
  /// **'Share with my agents'**
  String get shareWithMyAgents;

  /// No description provided for @sharedFolders.
  ///
  /// In en, this message translates to:
  /// **'Shared folders'**
  String get sharedFolders;

  /// No description provided for @fromYourProjects.
  ///
  /// In en, this message translates to:
  /// **'From your projects'**
  String get fromYourProjects;

  /// No description provided for @shareAFolderOfAProject.
  ///
  /// In en, this message translates to:
  /// **'Share a folder of a project\'\'s computer with your agents in every project. It stays on that computer; they read it, or change it if you allow writing.'**
  String get shareAFolderOfAProject;

  /// No description provided for @nothingSharedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing shared yet.'**
  String get nothingSharedYet;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @readAndWrite.
  ///
  /// In en, this message translates to:
  /// **'Read and write'**
  String get readAndWrite;

  /// No description provided for @stopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// No description provided for @shareAFolder.
  ///
  /// In en, this message translates to:
  /// **'Share a folder'**
  String get shareAFolder;

  /// No description provided for @thisComputer.
  ///
  /// In en, this message translates to:
  /// **'This computer'**
  String get thisComputer;

  /// No description provided for @agentsCannotReachPeopleSOwn.
  ///
  /// In en, this message translates to:
  /// **'Agents cannot reach people\'\'s own computers on this node: an administrator decides that. Share folders from your projects instead.'**
  String get agentsCannotReachPeopleSOwn;

  /// No description provided for @yourAdministratorAllowsAgentsOnPeople.
  ///
  /// In en, this message translates to:
  /// **'Your administrator allows agents on people\'\'s own computers. They work only inside the folders you share here, and each command and write is asked here first.'**
  String get yourAdministratorAllowsAgentsOnPeople;

  /// No description provided for @letAgentsUseThisComputer.
  ///
  /// In en, this message translates to:
  /// **'Let agents use this computer'**
  String get letAgentsUseThisComputer;

  /// No description provided for @shareAFolderOfThisComputer.
  ///
  /// In en, this message translates to:
  /// **'Share a folder of this computer'**
  String get shareAFolderOfThisComputer;

  /// No description provided for @yourComputers.
  ///
  /// In en, this message translates to:
  /// **'Your computers'**
  String get yourComputers;

  /// No description provided for @noneConnected.
  ///
  /// In en, this message translates to:
  /// **'None connected.'**
  String get noneConnected;

  /// No description provided for @attachAProjectFolder.
  ///
  /// In en, this message translates to:
  /// **'Attach a project folder'**
  String get attachAProjectFolder;

  /// No description provided for @manageSharedFolders.
  ///
  /// In en, this message translates to:
  /// **'Manage shared folders'**
  String get manageSharedFolders;

  /// No description provided for @youHaveNoProjectsWithA.
  ///
  /// In en, this message translates to:
  /// **'You have no projects with a computer yet.'**
  String get youHaveNoProjectsWithA;

  /// No description provided for @write.
  ///
  /// In en, this message translates to:
  /// **'Write {path}'**
  String write(Object path);

  /// No description provided for @wrote.
  ///
  /// In en, this message translates to:
  /// **'Wrote {path}'**
  String wrote(Object path);

  /// No description provided for @unknownTool.
  ///
  /// In en, this message translates to:
  /// **'unknown tool {tool}'**
  String unknownTool(Object tool);

  /// No description provided for @closeTasks.
  ///
  /// In en, this message translates to:
  /// **'Close tasks'**
  String get closeTasks;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @needYouWorking.
  ///
  /// In en, this message translates to:
  /// **'{needsYou} need{value} you · {working} working'**
  String needYouWorking(Object needsYou, Object value, Object working);

  /// No description provided for @inMotionSuggested.
  ///
  /// In en, this message translates to:
  /// **'{working} in motion · {suggested} suggested'**
  String inMotionSuggested(Object working, Object suggested);

  /// No description provided for @whatYourAgentsAreDoingAnd.
  ///
  /// In en, this message translates to:
  /// **'What your agents are doing and what needs you'**
  String get whatYourAgentsAreDoingAnd;

  /// No description provided for @look.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get look;

  /// No description provided for @lookNow.
  ///
  /// In en, this message translates to:
  /// **'Look now'**
  String get lookNow;

  /// No description provided for @quietBoard.
  ///
  /// In en, this message translates to:
  /// **'Quiet board'**
  String get quietBoard;

  /// No description provided for @onTheBoard.
  ///
  /// In en, this message translates to:
  /// **'{total} on the board'**
  String onTheBoard(Object total);

  /// No description provided for @working2.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get working2;

  /// No description provided for @suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get suggested;

  /// No description provided for @nothingInThisView.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this view'**
  String get nothingInThisView;

  /// No description provided for @aClearBoard.
  ///
  /// In en, this message translates to:
  /// **'A clear board'**
  String get aClearBoard;

  /// No description provided for @tryAnotherFilterOrLookFor.
  ///
  /// In en, this message translates to:
  /// **'Try another filter, or look for new suggestions.'**
  String get tryAnotherFilterOrLookFor;

  /// No description provided for @yourAgentsSuggestTasksHereAs.
  ///
  /// In en, this message translates to:
  /// **'Your agents suggest tasks here as they notice things, and every task you start shows its progress.'**
  String get yourAgentsSuggestTasksHereAs;

  /// No description provided for @yourBrief.
  ///
  /// In en, this message translates to:
  /// **'Your brief · {value}'**
  String yourBrief(Object value);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @allDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get allDay;

  /// No description provided for @aQuietDayNothingNeedsYou.
  ///
  /// In en, this message translates to:
  /// **'A quiet day: nothing needs you.'**
  String get aQuietDayNothingNeedsYou;

  /// No description provided for @resolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get resolve;

  /// No description provided for @responsibilities.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities'**
  String get responsibilities;

  /// No description provided for @demonstrations.
  ///
  /// In en, this message translates to:
  /// **'Demonstrations'**
  String get demonstrations;

  /// No description provided for @credentials.
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get credentials;

  /// No description provided for @agents2.
  ///
  /// In en, this message translates to:
  /// **'{title} · Agents'**
  String agents2(Object title);

  /// No description provided for @keepThisSkill.
  ///
  /// In en, this message translates to:
  /// **'Keep this skill'**
  String get keepThisSkill;

  /// No description provided for @stepsTheAgentFollows.
  ///
  /// In en, this message translates to:
  /// **'Steps the agent follows'**
  String get stepsTheAgentFollows;

  /// No description provided for @runDailyAtHhMmOptional.
  ///
  /// In en, this message translates to:
  /// **'Run daily at (HH:MM, optional)'**
  String get runDailyAtHhMmOptional;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @savedAsASkill.
  ///
  /// In en, this message translates to:
  /// **'Saved as a skill'**
  String get savedAsASkill;

  /// No description provided for @doATaskOnceOnThe.
  ///
  /// In en, this message translates to:
  /// **'Do a task once on the project computer while the Decillion assistant records it; an agent drafts a skill you review, then does it for you.'**
  String get doATaskOnceOnThe;

  /// No description provided for @recordingWorkOnTheProjectComputer.
  ///
  /// In en, this message translates to:
  /// **'Recording: work on the project computer, then stop here'**
  String get recordingWorkOnTheProjectComputer;

  /// No description provided for @startRecording.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get startRecording;

  /// No description provided for @draftingASkillFromIt.
  ///
  /// In en, this message translates to:
  /// **'Drafting a skill from it'**
  String get draftingASkillFromIt;

  /// No description provided for @stopAndDraftASkill.
  ///
  /// In en, this message translates to:
  /// **'Stop and draft a skill'**
  String get stopAndDraftASkill;

  /// No description provided for @demonstration.
  ///
  /// In en, this message translates to:
  /// **'Demonstration'**
  String get demonstration;

  /// No description provided for @reviewAndKeep.
  ///
  /// In en, this message translates to:
  /// **'Review and keep'**
  String get reviewAndKeep;

  /// No description provided for @discarded.
  ///
  /// In en, this message translates to:
  /// **'Discarded'**
  String get discarded;

  /// No description provided for @youOrATeammateHoldThe.
  ///
  /// In en, this message translates to:
  /// **'You (or a teammate) hold the computer: the agents wait.'**
  String get youOrATeammateHoldThe;

  /// No description provided for @anAgentAskedForAPerson.
  ///
  /// In en, this message translates to:
  /// **'An agent asked for a person: {value}'**
  String anAgentAskedForAPerson(Object value);

  /// No description provided for @theAgentsHoldTheComputer.
  ///
  /// In en, this message translates to:
  /// **'The agents hold the computer.'**
  String get theAgentsHoldTheComputer;

  /// No description provided for @couldNotLoadPolicy.
  ///
  /// In en, this message translates to:
  /// **'Could not load policy'**
  String get couldNotLoadPolicy;

  /// No description provided for @actionPolicy.
  ///
  /// In en, this message translates to:
  /// **'Action policy'**
  String get actionPolicy;

  /// No description provided for @theDefaultPolicyIsInEffect.
  ///
  /// In en, this message translates to:
  /// **'The default policy is in effect: it asks before sending, paying, signing or deleting, and lets work started on its own only read.'**
  String get theDefaultPolicyIsInEffect;

  /// No description provided for @thisScopeHasItsOwnPolicy.
  ///
  /// In en, this message translates to:
  /// **'This scope has its own policy.'**
  String get thisScopeHasItsOwnPolicy;

  /// No description provided for @oneCelRulePerLineA.
  ///
  /// In en, this message translates to:
  /// **'One CEL rule per line. A match refuses the action.'**
  String get oneCelRulePerLineA;

  /// No description provided for @aMatchAsksThePersonAllow.
  ///
  /// In en, this message translates to:
  /// **'A match asks the person (Allow once, Always allow, Refuse).'**
  String get aMatchAsksThePersonAllow;

  /// No description provided for @aMatchAllowsTheActionNothing.
  ///
  /// In en, this message translates to:
  /// **'A match allows the action. Nothing matching: refused.'**
  String get aMatchAllowsTheActionNothing;

  /// No description provided for @savePolicy.
  ///
  /// In en, this message translates to:
  /// **'Save policy'**
  String get savePolicy;

  /// No description provided for @startFromTheDefault.
  ///
  /// In en, this message translates to:
  /// **'Start from the default'**
  String get startFromTheDefault;

  /// No description provided for @tryAnAction.
  ///
  /// In en, this message translates to:
  /// **'Try an action'**
  String get tryAnAction;

  /// No description provided for @dryRunASampleRequestAgainst.
  ///
  /// In en, this message translates to:
  /// **'Dry-run a sample request against the rules above.'**
  String get dryRunASampleRequestAgainst;

  /// No description provided for @tool.
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get tool;

  /// No description provided for @effect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get effect;

  /// No description provided for @startedBy.
  ///
  /// In en, this message translates to:
  /// **'Started by'**
  String get startedBy;

  /// No description provided for @commandOptional.
  ///
  /// In en, this message translates to:
  /// **'Command (optional)'**
  String get commandOptional;

  /// No description provided for @decide.
  ///
  /// In en, this message translates to:
  /// **'Decide'**
  String get decide;

  /// No description provided for @theFirstRows.
  ///
  /// In en, this message translates to:
  /// **' (the first {cap} rows)'**
  String theFirstRows(Object cap);

  /// No description provided for @exportedRows.
  ///
  /// In en, this message translates to:
  /// **'Exported {rows} rows{note}'**
  String exportedRows(Object rows, Object note);

  /// No description provided for @savedRowsTo.
  ///
  /// In en, this message translates to:
  /// **'Saved {rows} rows{note} to {saved}'**
  String savedRowsTo(Object rows, Object note, Object saved);

  /// No description provided for @auditTrail.
  ///
  /// In en, this message translates to:
  /// **'Audit trail'**
  String get auditTrail;

  /// No description provided for @everyAgentActionWhoStartedIt2.
  ///
  /// In en, this message translates to:
  /// **'Every agent action, who started it and what was decided.'**
  String get everyAgentActionWhoStartedIt2;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @decision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get decision;

  /// No description provided for @anyDecision.
  ///
  /// In en, this message translates to:
  /// **'Any decision'**
  String get anyDecision;

  /// No description provided for @initiator.
  ///
  /// In en, this message translates to:
  /// **'Initiator'**
  String get initiator;

  /// No description provided for @anyInitiator.
  ///
  /// In en, this message translates to:
  /// **'Any initiator'**
  String get anyInitiator;

  /// No description provided for @unattendedOnly.
  ///
  /// In en, this message translates to:
  /// **'Unattended only'**
  String get unattendedOnly;

  /// No description provided for @nothingRecorded.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded'**
  String get nothingRecorded;

  /// No description provided for @nothingMatchesThisFilterYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches this filter yet.'**
  String get nothingMatchesThisFilterYet;

  /// No description provided for @startedBy2.
  ///
  /// In en, this message translates to:
  /// **'started by {value}'**
  String startedBy2(Object value);

  /// No description provided for @ofLabel.
  ///
  /// In en, this message translates to:
  /// **'{value}–{count} of {total}'**
  String ofLabel(Object value, Object count, Object total);

  /// No description provided for @networkAccess.
  ///
  /// In en, this message translates to:
  /// **'Network access'**
  String get networkAccess;

  /// No description provided for @whereThisProjectSComputerMay.
  ///
  /// In en, this message translates to:
  /// **'Where this project’s computer may connect.'**
  String get whereThisProjectSComputerMay;

  /// No description provided for @hosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get hosts;

  /// No description provided for @onePerLineApiExampleCom.
  ///
  /// In en, this message translates to:
  /// **'One per line: api.example.com, or *.example.com for its subdomains'**
  String get onePerLineApiExampleCom;

  /// No description provided for @alwaysReachable.
  ///
  /// In en, this message translates to:
  /// **'Always reachable: {value}'**
  String alwaysReachable(Object value);

  /// No description provided for @onlyTheProjectSOwnerChanges.
  ///
  /// In en, this message translates to:
  /// **'Only the project’s owner changes this.'**
  String get onlyTheProjectSOwnerChanges;

  /// No description provided for @eGStripeKey.
  ///
  /// In en, this message translates to:
  /// **'e.g. stripe_key'**
  String get eGStripeKey;

  /// No description provided for @valueOf.
  ///
  /// In en, this message translates to:
  /// **'Value of {name}'**
  String valueOf(Object name);

  /// No description provided for @savedCredentials.
  ///
  /// In en, this message translates to:
  /// **'Saved credentials'**
  String get savedCredentials;

  /// No description provided for @namesAndLengthsOnlyNeverValues.
  ///
  /// In en, this message translates to:
  /// **'Names and lengths only — never values. Agents use them as \'{\'\'{\'secret:name\'}\'\'}\'.'**
  String get namesAndLengthsOnlyNeverValues;

  /// No description provided for @noSavedCredentials.
  ///
  /// In en, this message translates to:
  /// **'No saved credentials'**
  String get noSavedCredentials;

  /// No description provided for @agentsAskForOneWithA.
  ///
  /// In en, this message translates to:
  /// **'Agents ask for one with a masked box when they need it.'**
  String get agentsAskForOneWithA;

  /// No description provided for @useAsSecret.
  ///
  /// In en, this message translates to:
  /// **'use as \'{\'\'{\'secret:{name}\'}\'\'}\''**
  String useAsSecret(Object name);

  /// No description provided for @ofReady.
  ///
  /// In en, this message translates to:
  /// **'{ready} of {count} ready'**
  String ofReady(Object ready, Object count);

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @allSet.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get allSet;

  /// No description provided for @everythingYourAssistantDependsOnIs.
  ///
  /// In en, this message translates to:
  /// **'Everything your assistant depends on is working.'**
  String get everythingYourAssistantDependsOnIs;

  /// No description provided for @finishTheseSoYourAssistantCan.
  ///
  /// In en, this message translates to:
  /// **'Finish these so your assistant can do its job.'**
  String get finishTheseSoYourAssistantCan;

  /// No description provided for @nothingToSetUp.
  ///
  /// In en, this message translates to:
  /// **'Nothing to set up'**
  String get nothingToSetUp;

  /// No description provided for @desk.
  ///
  /// In en, this message translates to:
  /// **'Desk'**
  String get desk;

  /// No description provided for @feed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get feed;

  /// No description provided for @docs.
  ///
  /// In en, this message translates to:
  /// **'Docs'**
  String get docs;

  /// No description provided for @links.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get links;

  /// No description provided for @previews.
  ///
  /// In en, this message translates to:
  /// **'Previews'**
  String get previews;

  /// No description provided for @workspaceSettings.
  ///
  /// In en, this message translates to:
  /// **'Workspace settings'**
  String get workspaceSettings;

  /// No description provided for @find2.
  ///
  /// In en, this message translates to:
  /// **'Find {toLowerCase}'**
  String find2(Object toLowerCase);

  /// No description provided for @openAWorkspaceToManageIts.
  ///
  /// In en, this message translates to:
  /// **'Open a workspace to manage its facilities.'**
  String get openAWorkspaceToManageIts;

  /// No description provided for @noAppsInThisWorkspaceYet.
  ///
  /// In en, this message translates to:
  /// **'No apps in this workspace yet — add one.'**
  String get noAppsInThisWorkspaceYet;

  /// No description provided for @needsYourSignIn.
  ///
  /// In en, this message translates to:
  /// **'Needs your sign-in'**
  String get needsYourSignIn;

  /// No description provided for @nothingHereYetUploadFilesTo.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Upload files to your workspace.'**
  String get nothingHereYetUploadFilesTo;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get nothingHere;

  /// No description provided for @noFilesInThisWorkspaceYet.
  ///
  /// In en, this message translates to:
  /// **'No files in this workspace yet. Upload one to see it here.'**
  String get noFilesInThisWorkspaceYet;

  /// No description provided for @workspaceFeedLiveNow.
  ///
  /// In en, this message translates to:
  /// **'Workspace feed · live now'**
  String get workspaceFeedLiveNow;

  /// No description provided for @activeNew.
  ///
  /// In en, this message translates to:
  /// **'{value} active · {value2} new'**
  String activeNew(Object value, Object value2);

  /// No description provided for @roomProfile.
  ///
  /// In en, this message translates to:
  /// **'Room profile'**
  String get roomProfile;

  /// No description provided for @removeFromWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Remove from workspace'**
  String get removeFromWorkspace;

  /// No description provided for @mcpServerWithSignIn.
  ///
  /// In en, this message translates to:
  /// **'MCP server, with sign-in'**
  String get mcpServerWithSignIn;

  /// No description provided for @nothingToAdd.
  ///
  /// In en, this message translates to:
  /// **'Nothing to add'**
  String get nothingToAdd;

  /// No description provided for @noBotsOfThisTypeAre.
  ///
  /// In en, this message translates to:
  /// **'No bots of this type are available yet. Create one in My bots or install from the market.'**
  String get noBotsOfThisTypeAre;

  /// No description provided for @add3.
  ///
  /// In en, this message translates to:
  /// **'Add {label}'**
  String add3(Object label);

  /// No description provided for @reconnectYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Reconnect your account'**
  String get reconnectYourAccount;

  /// No description provided for @connectYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Connect your account'**
  String get connectYourAccount;

  /// No description provided for @sendFailed.
  ///
  /// In en, this message translates to:
  /// **'Send failed: {e}'**
  String sendFailed(Object e);

  /// No description provided for @couldNotChangeIt.
  ///
  /// In en, this message translates to:
  /// **'Could not change it: {e}'**
  String couldNotChangeIt(Object e);

  /// No description provided for @createRoomFailed.
  ///
  /// In en, this message translates to:
  /// **'Create room failed: {e}'**
  String createRoomFailed(Object e);

  /// No description provided for @closeSpaceFeed.
  ///
  /// In en, this message translates to:
  /// **'Close space feed'**
  String get closeSpaceFeed;

  /// No description provided for @roomsAndWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Rooms and workspace'**
  String get roomsAndWorkspace;

  /// No description provided for @closeExplore.
  ///
  /// In en, this message translates to:
  /// **'Close explore'**
  String get closeExplore;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover;

  /// No description provided for @searchDiscover.
  ///
  /// In en, this message translates to:
  /// **'Search & discover'**
  String get searchDiscover;

  /// No description provided for @search3.
  ///
  /// In en, this message translates to:
  /// **'Search {workspace}…'**
  String search3(Object workspace);

  /// No description provided for @searchAllOfBuddy.
  ///
  /// In en, this message translates to:
  /// **'Search all of Buddy…'**
  String get searchAllOfBuddy;

  /// No description provided for @inLabel.
  ///
  /// In en, this message translates to:
  /// **'In {workspace}'**
  String inLabel(Object workspace);

  /// No description provided for @exploreBuddy.
  ///
  /// In en, this message translates to:
  /// **'Explore Buddy'**
  String get exploreBuddy;

  /// No description provided for @publicSpace.
  ///
  /// In en, this message translates to:
  /// **'Public space'**
  String get publicSpace;

  /// No description provided for @yourSpace.
  ///
  /// In en, this message translates to:
  /// **'Your space'**
  String get yourSpace;

  /// No description provided for @inTheMarket.
  ///
  /// In en, this message translates to:
  /// **'In the market · {kindLabel}'**
  String inTheMarket(Object kindLabel);

  /// No description provided for @fromYourFollowingFeed.
  ///
  /// In en, this message translates to:
  /// **'From your Following feed'**
  String get fromYourFollowingFeed;

  /// No description provided for @closePost.
  ///
  /// In en, this message translates to:
  /// **'Close post'**
  String get closePost;

  /// No description provided for @yourSpacesAndPublicSpaces.
  ///
  /// In en, this message translates to:
  /// **'Your spaces and public spaces'**
  String get yourSpacesAndPublicSpaces;

  /// No description provided for @postsOfThePeopleYouFollow.
  ///
  /// In en, this message translates to:
  /// **'Posts of the people you follow and your spaces'**
  String get postsOfThePeopleYouFollow;

  /// No description provided for @yourDirectChatsByWhoThey.
  ///
  /// In en, this message translates to:
  /// **'Your direct chats, by who they are with'**
  String get yourDirectChatsByWhoThey;

  /// No description provided for @fromTheMarket.
  ///
  /// In en, this message translates to:
  /// **'From the market'**
  String get fromTheMarket;

  /// No description provided for @discoverAcrossThePlatform.
  ///
  /// In en, this message translates to:
  /// **'Discover across the platform'**
  String get discoverAcrossThePlatform;

  /// No description provided for @resultsFromWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Results from {workspace} workspace'**
  String resultsFromWorkspace(Object workspace);

  /// No description provided for @noMatchingResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results'**
  String get noMatchingResults;

  /// No description provided for @tryAnotherQueryOrClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Try another query or clear filters.'**
  String get tryAnotherQueryOrClearFilters;

  /// No description provided for @personOnBuddy.
  ///
  /// In en, this message translates to:
  /// **'Person on Buddy'**
  String get personOnBuddy;

  /// No description provided for @room2.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get room2;

  /// No description provided for @space.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get space;

  /// No description provided for @post.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// No description provided for @postedToThisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Posted to this workspace'**
  String get postedToThisWorkspace;

  /// No description provided for @postFailed.
  ///
  /// In en, this message translates to:
  /// **'Post failed: {e}'**
  String postFailed(Object e);

  /// No description provided for @writeTo.
  ///
  /// In en, this message translates to:
  /// **'Write to {workspace}…'**
  String writeTo(Object workspace);

  /// No description provided for @universalFeed.
  ///
  /// In en, this message translates to:
  /// **'Universal feed'**
  String get universalFeed;

  /// No description provided for @publicPlatformPosts.
  ///
  /// In en, this message translates to:
  /// **'Public platform posts'**
  String get publicPlatformPosts;

  /// No description provided for @postsFromThisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Posts from this workspace'**
  String get postsFromThisWorkspace;

  /// No description provided for @noPostsInThisWorkspaceYet.
  ///
  /// In en, this message translates to:
  /// **'No posts in this workspace yet.'**
  String get noPostsInThisWorkspaceYet;

  /// No description provided for @writeAPostForThisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Write a post for this workspace…'**
  String get writeAPostForThisWorkspace;

  /// No description provided for @theProjectSDesktop.
  ///
  /// In en, this message translates to:
  /// **'The project’s desktop'**
  String get theProjectSDesktop;

  /// No description provided for @myDesk.
  ///
  /// In en, this message translates to:
  /// **'My desk'**
  String get myDesk;

  /// No description provided for @aFreeWhiteboardAppsOpenHere.
  ///
  /// In en, this message translates to:
  /// **'A free whiteboard: apps open here as draggable widgets. Add notes, shapes and arrows from the bar below, or ask an agent to lay it out.'**
  String get aFreeWhiteboardAppsOpenHere;

  /// No description provided for @appResultsOpenHereAsWindows.
  ///
  /// In en, this message translates to:
  /// **'App results open here as windows. Ask an agent, or open an app from the library.'**
  String get appResultsOpenHereAsWindows;

  /// No description provided for @tapToOpen2.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get tapToOpen2;

  /// No description provided for @anInteractivePageOfTheSpace.
  ///
  /// In en, this message translates to:
  /// **'An interactive page of the space'**
  String get anInteractivePageOfTheSpace;

  /// No description provided for @thisApp.
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get thisApp;

  /// No description provided for @opensWithItsOwnInterface.
  ///
  /// In en, this message translates to:
  /// **'Opens with its own interface'**
  String get opensWithItsOwnInterface;

  /// No description provided for @closeProfile.
  ///
  /// In en, this message translates to:
  /// **'Close profile'**
  String get closeProfile;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get notFound;

  /// No description provided for @unfollowed.
  ///
  /// In en, this message translates to:
  /// **'Unfollowed @{handle}'**
  String unfollowed(Object handle);

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following @{handle}'**
  String following(Object handle);

  /// No description provided for @isAlreadyInThisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in this workspace'**
  String isAlreadyInThisWorkspace(Object name);

  /// No description provided for @addedToThisWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to this workspace'**
  String addedToThisWorkspace(Object name);

  /// No description provided for @installed2.
  ///
  /// In en, this message translates to:
  /// **'Installed {name}'**
  String installed2(Object name);

  /// No description provided for @openAWorkspaceToInstall.
  ///
  /// In en, this message translates to:
  /// **'Open a workspace to install {name}'**
  String openAWorkspaceToInstall(Object name);

  /// No description provided for @youAreAlreadyAMemberOf.
  ///
  /// In en, this message translates to:
  /// **'You are already a member of {name}'**
  String youAreAlreadyAMemberOf(Object name);

  /// No description provided for @joined2.
  ///
  /// In en, this message translates to:
  /// **'Joined {name}'**
  String joined2(Object name);

  /// No description provided for @joined3.
  ///
  /// In en, this message translates to:
  /// **'Joined {spaceName}'**
  String joined3(Object spaceName);

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'Action failed: {e}'**
  String actionFailed(Object e);

  /// No description provided for @by2.
  ///
  /// In en, this message translates to:
  /// **'by @{ownerHandle}'**
  String by2(Object ownerHandle);

  /// No description provided for @public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get public;

  /// No description provided for @private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get private;

  /// No description provided for @onBuddy.
  ///
  /// In en, this message translates to:
  /// **'{name} (@{handle}) on Buddy'**
  String onBuddy(Object name, Object handle);

  /// No description provided for @onBuddy2.
  ///
  /// In en, this message translates to:
  /// **'{singular} \"{name}\" on Buddy'**
  String onBuddy2(Object singular, Object name);

  /// No description provided for @sharingIsNotAvailableHereThe.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available here; the profile was copied'**
  String get sharingIsNotAvailableHereThe;

  /// No description provided for @following2.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following2;

  /// No description provided for @followers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followers;

  /// No description provided for @noneYet.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get noneYet;

  /// No description provided for @recentPosts.
  ///
  /// In en, this message translates to:
  /// **'Recent posts'**
  String get recentPosts;

  /// No description provided for @noPostsYet2.
  ///
  /// In en, this message translates to:
  /// **'No posts yet.'**
  String get noPostsYet2;

  /// No description provided for @entities.
  ///
  /// In en, this message translates to:
  /// **'Entities'**
  String get entities;

  /// No description provided for @noRoomsYet.
  ///
  /// In en, this message translates to:
  /// **'No rooms yet.'**
  String get noRoomsYet;

  /// No description provided for @recentRoomActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent room activity'**
  String get recentRoomActivity;

  /// No description provided for @noMessagesYet2.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get noMessagesYet2;

  /// No description provided for @couldNotLoadWorkspaceSettings.
  ///
  /// In en, this message translates to:
  /// **'Could not load workspace settings.'**
  String get couldNotLoadWorkspaceSettings;

  /// No description provided for @budgetSaved2.
  ///
  /// In en, this message translates to:
  /// **'Budget saved.'**
  String get budgetSaved2;

  /// No description provided for @budgetFailed.
  ///
  /// In en, this message translates to:
  /// **'Budget failed: {e}'**
  String budgetFailed(Object e);

  /// No description provided for @workspaceNameCannotBeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Workspace name cannot be empty.'**
  String get workspaceNameCannotBeEmpty;

  /// No description provided for @workspaceSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Workspace settings saved.'**
  String get workspaceSettingsSaved;

  /// No description provided for @delete5.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String delete5(Object name);

  /// No description provided for @thisDeletesTheRoomAndIts.
  ///
  /// In en, this message translates to:
  /// **'This deletes the room and its messages. This cannot be undone.'**
  String get thisDeletesTheRoomAndIts;

  /// No description provided for @deleteRoom.
  ///
  /// In en, this message translates to:
  /// **'Delete room'**
  String get deleteRoom;

  /// No description provided for @roomDeleted.
  ///
  /// In en, this message translates to:
  /// **'Room deleted.'**
  String get roomDeleted;

  /// No description provided for @invitedTo.
  ///
  /// In en, this message translates to:
  /// **'@{handle} invited to {name}.'**
  String invitedTo(Object handle, Object name);

  /// No description provided for @inviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Invite failed: {e}'**
  String inviteFailed(Object e);

  /// No description provided for @roleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Role updated.'**
  String get roleUpdated;

  /// No description provided for @roleUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Role update failed: {e}'**
  String roleUpdateFailed(Object e);

  /// No description provided for @thisMember.
  ///
  /// In en, this message translates to:
  /// **'this member'**
  String get thisMember;

  /// No description provided for @remove4.
  ///
  /// In en, this message translates to:
  /// **'Remove @{handle}?'**
  String remove4(Object handle);

  /// No description provided for @theyWillLoseAccessToAnd.
  ///
  /// In en, this message translates to:
  /// **'They will lose access to {name} and its rooms.'**
  String theyWillLoseAccessToAnd(Object name);

  /// No description provided for @removeMember.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get removeMember;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'@{handle} removed.'**
  String removed(Object handle);

  /// No description provided for @removeFailed.
  ///
  /// In en, this message translates to:
  /// **'Remove failed: {e}'**
  String removeFailed(Object e);

  /// No description provided for @youWillLoseAccessToThis.
  ///
  /// In en, this message translates to:
  /// **'You will lose access to this workspace, its rooms and its agents. You can rejoin later if you are invited again.'**
  String get youWillLoseAccessToThis;

  /// No description provided for @leaveWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Leave workspace'**
  String get leaveWorkspace;

  /// No description provided for @leaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Leave failed: {e}'**
  String leaveFailed(Object e);

  /// No description provided for @thisPermanentlyDeletesTheWorkspaceIts.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the workspace, its rooms, files, posts and agents. This cannot be undone.'**
  String get thisPermanentlyDeletesTheWorkspaceIts;

  /// No description provided for @deleteWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Delete workspace'**
  String get deleteWorkspace;

  /// No description provided for @wasDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} was deleted.'**
  String wasDeleted(Object name);

  /// No description provided for @workspacePicture.
  ///
  /// In en, this message translates to:
  /// **'workspace picture'**
  String get workspacePicture;

  /// No description provided for @responsibilitiesDemonstrationsTheComputerIts.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities, demonstrations, the computer, its network, credentials, policy and audit'**
  String get responsibilitiesDemonstrationsTheComputerIts;

  /// No description provided for @publicWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Public workspace'**
  String get publicWorkspace;

  /// No description provided for @anyoneCanDiscoverAndJoinPrivate.
  ///
  /// In en, this message translates to:
  /// **'Anyone can discover and join. Private spaces require an invite.'**
  String get anyoneCanDiscoverAndJoinPrivate;

  /// No description provided for @onlyTheWorkspaceOwnerCanChange.
  ///
  /// In en, this message translates to:
  /// **'Only the workspace owner can change visibility.'**
  String get onlyTheWorkspaceOwnerCanChange;

  /// No description provided for @owner2.
  ///
  /// In en, this message translates to:
  /// **'OWNER · {value}'**
  String owner2(Object value);

  /// No description provided for @yourRole.
  ///
  /// In en, this message translates to:
  /// **'YOUR ROLE · {toUpperCase}'**
  String yourRole(Object toUpperCase);

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @inviteMember.
  ///
  /// In en, this message translates to:
  /// **'Invite member'**
  String get inviteMember;

  /// No description provided for @noMembersYetInviteSomeoneTo.
  ///
  /// In en, this message translates to:
  /// **'No members yet — invite someone to collaborate.'**
  String get noMembersYetInviteSomeoneTo;

  /// No description provided for @llmUsage.
  ///
  /// In en, this message translates to:
  /// **'LLM usage'**
  String get llmUsage;

  /// No description provided for @noTokenUsageYet.
  ///
  /// In en, this message translates to:
  /// **'No token usage yet.'**
  String get noTokenUsageYet;

  /// No description provided for @perRoomChat.
  ///
  /// In en, this message translates to:
  /// **'Per room chat'**
  String get perRoomChat;

  /// No description provided for @perAgent.
  ///
  /// In en, this message translates to:
  /// **'Per agent'**
  String get perAgent;

  /// No description provided for @inOut2.
  ///
  /// In en, this message translates to:
  /// **'{usageTokens} in / {usageTokens2} out'**
  String inOut2(Object usageTokens, Object usageTokens2);

  /// No description provided for @deleteThisWorkspaceForeverAllRooms.
  ///
  /// In en, this message translates to:
  /// **'Delete this workspace forever. All rooms, files, posts and agents will be removed. This cannot be undone.'**
  String get deleteThisWorkspaceForeverAllRooms;

  /// No description provided for @leaveThisWorkspaceYouWillLose.
  ///
  /// In en, this message translates to:
  /// **'Leave this workspace. You will lose access to its rooms and agents. The workspace remains available to its other members.'**
  String get leaveThisWorkspaceYouWillLose;

  /// No description provided for @manageMember.
  ///
  /// In en, this message translates to:
  /// **'Manage member'**
  String get manageMember;

  /// No description provided for @setAsMember.
  ///
  /// In en, this message translates to:
  /// **'Set as member'**
  String get setAsMember;

  /// No description provided for @setAsAdmin.
  ///
  /// In en, this message translates to:
  /// **'Set as admin'**
  String get setAsAdmin;

  /// No description provided for @setAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Set as guest'**
  String get setAsGuest;

  /// No description provided for @inviteToWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Invite to workspace'**
  String get inviteToWorkspace;

  /// No description provided for @searchByHandle.
  ///
  /// In en, this message translates to:
  /// **'Search by handle'**
  String get searchByHandle;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send invite'**
  String get sendInvite;

  /// No description provided for @delete6.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{value}\"?'**
  String delete6(Object value);

  /// No description provided for @itStopsFiringAndItsRun.
  ///
  /// In en, this message translates to:
  /// **'It stops firing and its run history is removed.'**
  String get itStopsFiringAndItsRun;

  /// No description provided for @scheduledTask.
  ///
  /// In en, this message translates to:
  /// **'{roomName} · {count} scheduled task{value}'**
  String scheduledTask(Object roomName, Object count, Object value);

  /// No description provided for @newRoutine.
  ///
  /// In en, this message translates to:
  /// **'New routine'**
  String get newRoutine;

  /// No description provided for @couldNotLoadRoutines.
  ///
  /// In en, this message translates to:
  /// **'Could not load routines'**
  String get couldNotLoadRoutines;

  /// No description provided for @noRoutinesYet.
  ///
  /// In en, this message translates to:
  /// **'No routines yet'**
  String get noRoutinesYet;

  /// No description provided for @scheduleADelayedOrPeriodicTask.
  ///
  /// In en, this message translates to:
  /// **'Schedule a delayed or periodic task: it fires by itself, passes to an agent, or runs inline.'**
  String get scheduleADelayedOrPeriodicTask;

  /// No description provided for @createFirstRoutine.
  ///
  /// In en, this message translates to:
  /// **'Create first routine'**
  String get createFirstRoutine;

  /// No description provided for @noRoutines.
  ///
  /// In en, this message translates to:
  /// **'No {value} routines'**
  String noRoutines(Object value);

  /// No description provided for @routinesShowUpHereWhenThey.
  ///
  /// In en, this message translates to:
  /// **'Routines show up here when they are {value}.'**
  String routinesShowUpHereWhenThey(Object value);

  /// No description provided for @nextRun.
  ///
  /// In en, this message translates to:
  /// **'Next run · '**
  String get nextRun;

  /// No description provided for @untitledRoutine.
  ///
  /// In en, this message translates to:
  /// **'Untitled routine'**
  String get untitledRoutine;

  /// No description provided for @every.
  ///
  /// In en, this message translates to:
  /// **'Every {fmtDur}'**
  String every(Object fmtDur);

  /// No description provided for @onceAfter.
  ///
  /// In en, this message translates to:
  /// **'Once, after {fmtDur}'**
  String onceAfter(Object fmtDur);

  /// No description provided for @runsInline.
  ///
  /// In en, this message translates to:
  /// **'Runs inline'**
  String get runsInline;

  /// No description provided for @agent2.
  ///
  /// In en, this message translates to:
  /// **'Agent {target}'**
  String agent2(Object target);

  /// No description provided for @next2.
  ///
  /// In en, this message translates to:
  /// **'Next {fmtRel}'**
  String next2(Object fmtRel);

  /// No description provided for @last.
  ///
  /// In en, this message translates to:
  /// **'Last {fmtRel}'**
  String last(Object fmtRel);

  /// No description provided for @untilNextRun.
  ///
  /// In en, this message translates to:
  /// **'{round}% until next run'**
  String untilNextRun(Object round);

  /// No description provided for @routineActions.
  ///
  /// In en, this message translates to:
  /// **'Routine actions'**
  String get routineActions;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @onceFromNow.
  ///
  /// In en, this message translates to:
  /// **'once, {fmtDur} from now'**
  String onceFromNow(Object fmtDur);

  /// No description provided for @aTaskThatRunsByItself.
  ///
  /// In en, this message translates to:
  /// **'A task that runs by itself, once or on a schedule.'**
  String get aTaskThatRunsByItself;

  /// No description provided for @eGMorningScan.
  ///
  /// In en, this message translates to:
  /// **'e.g. Morning scan'**
  String get eGMorningScan;

  /// No description provided for @once.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get once;

  /// No description provided for @runsASingleTimeAfterThe.
  ///
  /// In en, this message translates to:
  /// **'Runs a single time after the delay.'**
  String get runsASingleTimeAfterThe;

  /// No description provided for @repeating.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get repeating;

  /// No description provided for @runsAgainAndAgainOnA.
  ///
  /// In en, this message translates to:
  /// **'Runs again and again on a fixed interval.'**
  String get runsAgainAndAgainOnA;

  /// No description provided for @runAfter.
  ///
  /// In en, this message translates to:
  /// **'Run after'**
  String get runAfter;

  /// No description provided for @runEvery.
  ///
  /// In en, this message translates to:
  /// **'Run every'**
  String get runEvery;

  /// No description provided for @whoDoesIt.
  ///
  /// In en, this message translates to:
  /// **'Who does it'**
  String get whoDoesIt;

  /// No description provided for @theRoutineRunsTheTaskItself.
  ///
  /// In en, this message translates to:
  /// **'The routine runs the task itself.'**
  String get theRoutineRunsTheTaskItself;

  /// No description provided for @theTaskIsHandedToThis.
  ///
  /// In en, this message translates to:
  /// **'The task is handed to this agent.'**
  String get theTaskIsHandedToThis;

  /// No description provided for @runInline.
  ///
  /// In en, this message translates to:
  /// **'Run inline'**
  String get runInline;

  /// No description provided for @currentAgent.
  ///
  /// In en, this message translates to:
  /// **'Current agent'**
  String get currentAgent;

  /// No description provided for @task.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get task;

  /// No description provided for @whatShouldTheRoutineDo.
  ///
  /// In en, this message translates to:
  /// **'What should the routine do?'**
  String get whatShouldTheRoutineDo;

  /// No description provided for @runs.
  ///
  /// In en, this message translates to:
  /// **'Runs {preview}'**
  String runs(Object preview);

  /// No description provided for @mS.
  ///
  /// In en, this message translates to:
  /// **'{m}m {s}s'**
  String mS(Object m, Object s);

  /// No description provided for @hM2.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String hM2(Object h, Object m);

  /// No description provided for @replaceTheComputer.
  ///
  /// In en, this message translates to:
  /// **'Replace the computer?'**
  String get replaceTheComputer;

  /// No description provided for @itIsRebuiltFromTheLatest.
  ///
  /// In en, this message translates to:
  /// **'It is rebuilt from the latest image. Everything in its files is kept; programs running on it stop.'**
  String get itIsRebuiltFromTheLatest;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @readingTheComputer.
  ///
  /// In en, this message translates to:
  /// **'Reading the computer…'**
  String get readingTheComputer;

  /// No description provided for @sleepsAfterWithNothingUsingIt.
  ///
  /// In en, this message translates to:
  /// **'Sleeps after {minutes} with nothing using it.'**
  String sleepsAfterWithNothingUsingIt(Object minutes);

  /// No description provided for @wakeItToStartTheProject.
  ///
  /// In en, this message translates to:
  /// **'Wake it to start the project’s computer.'**
  String get wakeItToStartTheProject;

  /// No description provided for @itsFilesAreKeptWhileIt.
  ///
  /// In en, this message translates to:
  /// **'Its files are kept while it sleeps.'**
  String get itsFilesAreKeptWhileIt;

  /// No description provided for @thisTakesAFewSeconds.
  ///
  /// In en, this message translates to:
  /// **'This takes a few seconds.'**
  String get thisTakesAFewSeconds;

  /// No description provided for @reconnectingToTheNode.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to the node…'**
  String get reconnectingToTheNode;

  /// No description provided for @sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleep;

  /// No description provided for @wakeUp.
  ///
  /// In en, this message translates to:
  /// **'Wake up'**
  String get wakeUp;

  /// No description provided for @decillionAgentsAgentsMd.
  ///
  /// In en, this message translates to:
  /// **'.decillion/agents/{agent}/AGENTS.md'**
  String decillionAgentsAgentsMd(Object agent);

  /// No description provided for @memorySaved.
  ///
  /// In en, this message translates to:
  /// **'Memory saved'**
  String get memorySaved;

  /// No description provided for @theseNotesHaveChangesThatAre.
  ///
  /// In en, this message translates to:
  /// **'These notes have changes that are not saved.'**
  String get theseNotesHaveChangesThatAre;

  /// No description provided for @whatEveryAgentHereKnowsConventions.
  ///
  /// In en, this message translates to:
  /// **'What every agent here knows: conventions, decisions, where things are.'**
  String get whatEveryAgentHereKnowsConventions;

  /// No description provided for @whatKeepsForItself.
  ///
  /// In en, this message translates to:
  /// **'What {name} keeps for itself.'**
  String whatKeepsForItself(Object name);

  /// No description provided for @shared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get shared;

  /// No description provided for @loading2.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading2;

  /// No description provided for @unsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChanges;

  /// No description provided for @nothingWrittenYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing written yet.'**
  String get nothingWrittenYet;

  /// No description provided for @remove5.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}?'**
  String remove5(Object title);

  /// No description provided for @itsLinkStopsWorkingTheApp.
  ///
  /// In en, this message translates to:
  /// **'Its link stops working. The app itself keeps running on the computer and can be published again.'**
  String get itsLinkStopsWorkingTheApp;

  /// No description provided for @publishAPort.
  ///
  /// In en, this message translates to:
  /// **'Publish a port'**
  String get publishAPort;

  /// No description provided for @noPreviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No previews yet'**
  String get noPreviewsYet;

  /// No description provided for @whenAnAppRunsOnThe.
  ///
  /// In en, this message translates to:
  /// **'When an app runs on the computer, publish its port to open it here. Agents publish what they build too.'**
  String get whenAnAppRunsOnThe;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port {port}'**
  String port(Object port);

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @givesWhatAnAppServesOn.
  ///
  /// In en, this message translates to:
  /// **'Gives what an app serves on the computer a private link that members of this space can open.'**
  String get givesWhatAnAppServesOn;

  /// No description provided for @port2.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port2;

  /// No description provided for @myApp.
  ///
  /// In en, this message translates to:
  /// **'My app'**
  String get myApp;

  /// No description provided for @notStartedYet.
  ///
  /// In en, this message translates to:
  /// **'Not started yet'**
  String get notStartedYet;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get starting;

  /// No description provided for @stoppedWithAnError.
  ///
  /// In en, this message translates to:
  /// **'Stopped with an error'**
  String get stoppedWithAnError;

  /// No description provided for @wakingUp.
  ///
  /// In en, this message translates to:
  /// **'Waking up…'**
  String get wakingUp;

  /// No description provided for @goingToSleep.
  ///
  /// In en, this message translates to:
  /// **'Going to sleep…'**
  String get goingToSleep;

  /// No description provided for @replacing.
  ///
  /// In en, this message translates to:
  /// **'Replacing…'**
  String get replacing;

  /// No description provided for @computerScreen.
  ///
  /// In en, this message translates to:
  /// **'Computer screen, {label}'**
  String computerScreen(Object label);

  /// No description provided for @wakeItToStartItsDesktop.
  ///
  /// In en, this message translates to:
  /// **'Wake it to start its desktop.'**
  String get wakeItToStartItsDesktop;

  /// No description provided for @liveViewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live view unavailable'**
  String get liveViewUnavailable;

  /// No description provided for @theDesktopCouldNotStart.
  ///
  /// In en, this message translates to:
  /// **'The desktop could not start.\n{reason}'**
  String theDesktopCouldNotStart(Object reason);

  /// No description provided for @startingTheDesktop.
  ///
  /// In en, this message translates to:
  /// **'Starting the desktop…'**
  String get startingTheDesktop;

  /// No description provided for @theComputerDidNotWake.
  ///
  /// In en, this message translates to:
  /// **'The computer did not wake: {e}'**
  String theComputerDidNotWake(Object e);

  /// No description provided for @reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnect;

  /// No description provided for @fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// No description provided for @thePage.
  ///
  /// In en, this message translates to:
  /// **'the page'**
  String get thePage;

  /// No description provided for @didNotStartOnTheComputer.
  ///
  /// In en, this message translates to:
  /// **'{name} did not start on the computer.'**
  String didNotStartOnTheComputer(Object name);

  /// No description provided for @nothingIsAnsweringForYetAsk.
  ///
  /// In en, this message translates to:
  /// **'Nothing is answering for {name} yet. Ask the team to start it, then try again.'**
  String nothingIsAnsweringForYetAsk(Object name);

  /// No description provided for @theComputerCouldNotBeWoken.
  ///
  /// In en, this message translates to:
  /// **'The computer could not be woken: {short}'**
  String theComputerCouldNotBeWoken(Object short);

  /// No description provided for @starting2.
  ///
  /// In en, this message translates to:
  /// **'Starting {name}…'**
  String starting2(Object name);

  /// No description provided for @wakingTheComputer.
  ///
  /// In en, this message translates to:
  /// **'Waking the computer…'**
  String get wakingTheComputer;

  /// No description provided for @makingSureItIsRunningAnd.
  ///
  /// In en, this message translates to:
  /// **'Making sure it is running and reachable.'**
  String get makingSureItIsRunningAnd;

  /// No description provided for @itSleptWhileNothingUsedIt.
  ///
  /// In en, this message translates to:
  /// **'It slept while nothing used it. This takes a few seconds.'**
  String get itSleptWhileNothingUsedIt;

  /// No description provided for @notAvailableRightNow.
  ///
  /// In en, this message translates to:
  /// **'Not available right now'**
  String get notAvailableRightNow;

  /// No description provided for @theComputerFellAsleep.
  ///
  /// In en, this message translates to:
  /// **'The computer fell asleep'**
  String get theComputerFellAsleep;

  /// No description provided for @nothingWasUsingItSoIt.
  ///
  /// In en, this message translates to:
  /// **'Nothing was using it, so it went to sleep. Its files are kept.'**
  String get nothingWasUsingItSoIt;

  /// No description provided for @computer2.
  ///
  /// In en, this message translates to:
  /// **'Computer {toLowerCase}'**
  String computer2(Object toLowerCase);

  /// No description provided for @opensInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Opens in the app'**
  String get opensInTheApp;

  /// No description provided for @asleepWakesWhenOpened.
  ///
  /// In en, this message translates to:
  /// **'Asleep · wakes when opened'**
  String get asleepWakesWhenOpened;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @createAProjectAddAgentsAnd.
  ///
  /// In en, this message translates to:
  /// **'Create a project, add agents and apps, and work in rooms and chats. Your personal Decillion assistant has a chat of its own. Invite people, share files, and let agents handle research and routine work with your approval.'**
  String get createAProjectAddAgentsAnd;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm action'**
  String get confirmAction;

  /// No description provided for @thisApp2.
  ///
  /// In en, this message translates to:
  /// **'this app'**
  String get thisApp2;

  /// No description provided for @connectYourAccount2.
  ///
  /// In en, this message translates to:
  /// **'Connect your {account} account'**
  String connectYourAccount2(Object account);

  /// No description provided for @everyoneInThisSpaceUsesIt.
  ///
  /// In en, this message translates to:
  /// **'Everyone in this space uses it with their own account. Connect yours to use it here.'**
  String get everyoneInThisSpaceUsesIt;

  /// No description provided for @tool2.
  ///
  /// In en, this message translates to:
  /// **'tool-{botId}-{identityHashCode}'**
  String tool2(Object botId, Object identityHashCode);

  /// No description provided for @thisAppHasNoScreen.
  ///
  /// In en, this message translates to:
  /// **'This app has no screen.'**
  String get thisAppHasNoScreen;

  /// No description provided for @couldNotOpenTheApp.
  ///
  /// In en, this message translates to:
  /// **'Could not open the app'**
  String get couldNotOpenTheApp;

  /// No description provided for @program.
  ///
  /// In en, this message translates to:
  /// **'Program'**
  String get program;

  /// No description provided for @elpianBytecode.
  ///
  /// In en, this message translates to:
  /// **'Elpian bytecode'**
  String get elpianBytecode;

  /// No description provided for @uploadOrWriteTheBackendProgram.
  ///
  /// In en, this message translates to:
  /// **'Upload or write the backend program.'**
  String get uploadOrWriteTheBackendProgram;

  /// No description provided for @enterTheMcpServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter the MCP server URL.'**
  String get enterTheMcpServerUrl;

  /// No description provided for @uploadOrWriteTheFrontendProgram.
  ///
  /// In en, this message translates to:
  /// **'Upload or write the frontend program.'**
  String get uploadOrWriteTheFrontendProgram;

  /// No description provided for @createApp.
  ///
  /// In en, this message translates to:
  /// **'Create app'**
  String get createApp;

  /// No description provided for @changeItsNameDescriptionBackendProgram.
  ///
  /// In en, this message translates to:
  /// **'Change its name, description, backend program or frontend. Where it runs stays as it is.'**
  String get changeItsNameDescriptionBackendProgram;

  /// No description provided for @aBackendWhoseMicrotoolsAgentsAnd.
  ///
  /// In en, this message translates to:
  /// **'A backend whose microtools agents and people use, and a frontend people use it through.'**
  String get aBackendWhoseMicrotoolsAgentsAnd;

  /// No description provided for @eGWeatherDesk.
  ///
  /// In en, this message translates to:
  /// **'e.g. Weather desk'**
  String get eGWeatherDesk;

  /// No description provided for @whatItDoesAgentsReadThis.
  ///
  /// In en, this message translates to:
  /// **'What it does — agents read this too'**
  String get whatItDoesAgentsReadThis;

  /// No description provided for @backend.
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get backend;

  /// No description provided for @whereItRuns.
  ///
  /// In en, this message translates to:
  /// **'Where it runs'**
  String get whereItRuns;

  /// No description provided for @externalLabel.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get externalLabel;

  /// No description provided for @anMcpServerYouAlreadyRun.
  ///
  /// In en, this message translates to:
  /// **'An MCP server you already run. Its tools become this app’s microtools.'**
  String get anMcpServerYouAlreadyRun;

  /// No description provided for @runsOnThisNodeAsA.
  ///
  /// In en, this message translates to:
  /// **'Runs on this node as a service of its own, for every space it is added to; it knows which person or agent asks, from which space and room.'**
  String get runsOnThisNodeAsA;

  /// No description provided for @installedIntoTheSandboxOfEach.
  ///
  /// In en, this message translates to:
  /// **'Installed into the sandbox of each space that adds it, and serves only that space.'**
  String get installedIntoTheSandboxOfEach;

  /// No description provided for @whatPeopleSee.
  ///
  /// In en, this message translates to:
  /// **'What people see'**
  String get whatPeopleSee;

  /// No description provided for @onlyAgentsUseItThroughIts.
  ///
  /// In en, this message translates to:
  /// **'Only agents use it, through its microtools.'**
  String get onlyAgentsUseItThroughIts;

  /// No description provided for @staticLabel.
  ///
  /// In en, this message translates to:
  /// **'Static'**
  String get staticLabel;

  /// No description provided for @yourProgramOnTheElpianVm.
  ///
  /// In en, this message translates to:
  /// **'Your program, on the Elpian VM or QuickJS. It calls microtools with askHost(\'\'tool.call\'\', [name, args]).'**
  String get yourProgramOnTheElpianVm;

  /// No description provided for @mcpServerUrl.
  ///
  /// In en, this message translates to:
  /// **'MCP server URL'**
  String get mcpServerUrl;

  /// No description provided for @eachPersonSignsIn.
  ///
  /// In en, this message translates to:
  /// **'Each person signs in'**
  String get eachPersonSignsIn;

  /// No description provided for @otherwiseEveryoneUsesTheCredentialBelow.
  ///
  /// In en, this message translates to:
  /// **'Otherwise everyone uses the credential below.'**
  String get otherwiseEveryoneUsesTheCredentialBelow;

  /// No description provided for @accessTokenOptional.
  ///
  /// In en, this message translates to:
  /// **'Access token (optional)'**
  String get accessTokenOptional;

  /// No description provided for @elpianVm.
  ///
  /// In en, this message translates to:
  /// **'Elpian VM'**
  String get elpianVm;

  /// No description provided for @dartOrTheElpianJsSubset.
  ///
  /// In en, this message translates to:
  /// **'Dart or the Elpian JS subset, compiled to Elpian bytecode.'**
  String get dartOrTheElpianJsSubset;

  /// No description provided for @plainJavascript.
  ///
  /// In en, this message translates to:
  /// **'Plain JavaScript.'**
  String get plainJavascript;

  /// No description provided for @docker.
  ///
  /// In en, this message translates to:
  /// **'Docker'**
  String get docker;

  /// No description provided for @yourImageServingMcpOnIts.
  ///
  /// In en, this message translates to:
  /// **'Your image, serving MCP on its port.'**
  String get yourImageServingMcpOnIts;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @dart.
  ///
  /// In en, this message translates to:
  /// **'Dart'**
  String get dart;

  /// No description provided for @mcpPath.
  ///
  /// In en, this message translates to:
  /// **'MCP path'**
  String get mcpPath;

  /// No description provided for @backendProgram.
  ///
  /// In en, this message translates to:
  /// **'Backend program'**
  String get backendProgram;

  /// No description provided for @whatItsServiceIsGivenBigger.
  ///
  /// In en, this message translates to:
  /// **'What its service is given; bigger costs more per minute.'**
  String get whatItsServiceIsGivenBigger;

  /// No description provided for @small256Mb.
  ///
  /// In en, this message translates to:
  /// **'Small · 256 MB'**
  String get small256Mb;

  /// No description provided for @standard512Mb.
  ///
  /// In en, this message translates to:
  /// **'Standard · 512 MB'**
  String get standard512Mb;

  /// No description provided for @large2Gb.
  ///
  /// In en, this message translates to:
  /// **'Large · 2 GB'**
  String get large2Gb;

  /// No description provided for @externalMcpServer.
  ///
  /// In en, this message translates to:
  /// **'External MCP server'**
  String get externalMcpServer;

  /// No description provided for @managed2.
  ///
  /// In en, this message translates to:
  /// **'Managed · {value}'**
  String managed2(Object value);

  /// No description provided for @installed3.
  ///
  /// In en, this message translates to:
  /// **'Installed · {value}'**
  String installed3(Object value);

  /// No description provided for @toRunItElsewhereOrFrom.
  ///
  /// In en, this message translates to:
  /// **'{where} — {image}:{port}{path}. To run it elsewhere or from another image, create a new app.'**
  String toRunItElsewhereOrFrom(
    Object where,
    Object image,
    Object port,
    Object path,
  );

  /// No description provided for @toRunItElsewhereCreateA.
  ///
  /// In en, this message translates to:
  /// **'{where}. To run it elsewhere, create a new app.'**
  String toRunItElsewhereCreateA(Object where);

  /// No description provided for @newAccessTokenOptional.
  ///
  /// In en, this message translates to:
  /// **'New access token (optional)'**
  String get newAccessTokenOptional;

  /// No description provided for @leaveBlankToKeepTheCurrent.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current one'**
  String get leaveBlankToKeepTheCurrent;

  /// No description provided for @compiledToBytecodeByTheNode.
  ///
  /// In en, this message translates to:
  /// **'Compiled to bytecode by the node, or upload what elpian build produced.'**
  String get compiledToBytecodeByTheNode;

  /// No description provided for @uploadCompiledBytecodeBcOptional.
  ///
  /// In en, this message translates to:
  /// **'Upload compiled bytecode (.bc, optional)'**
  String get uploadCompiledBytecodeBcOptional;

  /// No description provided for @frontendProgram.
  ///
  /// In en, this message translates to:
  /// **'Frontend program'**
  String get frontendProgram;

  /// No description provided for @useTheDashboardExampleChartsA.
  ///
  /// In en, this message translates to:
  /// **'Use the dashboard example (charts, a table)'**
  String get useTheDashboardExampleChartsA;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @theAppCouldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'The app could not open'**
  String get theAppCouldNotOpen;

  /// No description provided for @unchangedLines.
  ///
  /// In en, this message translates to:
  /// **'{count} unchanged lines'**
  String unchangedLines(Object count);

  /// No description provided for @tooLongForAQrCode.
  ///
  /// In en, this message translates to:
  /// **'Too long for a QR code'**
  String get tooLongForAQrCode;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// No description provided for @qrCode.
  ///
  /// In en, this message translates to:
  /// **'QR code: {data}'**
  String qrCode(Object data);

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @ofLabel2.
  ///
  /// In en, this message translates to:
  /// **'{value}–{value2} of {total}'**
  String ofLabel2(Object value, Object value2, Object total);

  /// No description provided for @tag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tag;

  /// No description provided for @avatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get avatar;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @clock.
  ///
  /// In en, this message translates to:
  /// **'Clock'**
  String get clock;

  /// No description provided for @countdown.
  ///
  /// In en, this message translates to:
  /// **'Countdown'**
  String get countdown;

  /// No description provided for @pagination.
  ///
  /// In en, this message translates to:
  /// **'Pagination'**
  String get pagination;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @runningTotal.
  ///
  /// In en, this message translates to:
  /// **'Running total'**
  String get runningTotal;

  /// No description provided for @inLabel2.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get inLabel2;

  /// No description provided for @out.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get out;

  /// No description provided for @flow.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get flow;

  /// No description provided for @january.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get january;

  /// No description provided for @february.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get february;

  /// No description provided for @march.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get march;

  /// No description provided for @april.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get april;

  /// No description provided for @june.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get june;

  /// No description provided for @july.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get july;

  /// No description provided for @august.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get august;

  /// No description provided for @september.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get september;

  /// No description provided for @october.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get october;

  /// No description provided for @november.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get november;

  /// No description provided for @december.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get december;

  /// No description provided for @aRadarNeedsThreeOrMore.
  ///
  /// In en, this message translates to:
  /// **'A radar needs three or more axes'**
  String get aRadarNeedsThreeOrMore;

  /// No description provided for @count.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get count;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @max.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get max;

  /// No description provided for @median.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get median;

  /// No description provided for @min3.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get min3;

  /// No description provided for @outliers.
  ///
  /// In en, this message translates to:
  /// **'Outliers'**
  String get outliers;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @microtoolNameRequired.
  ///
  /// In en, this message translates to:
  /// **'microtool name required'**
  String get microtoolNameRequired;

  /// No description provided for @toolCompactTakesASummaryObject.
  ///
  /// In en, this message translates to:
  /// **'tool.compact takes a summary object'**
  String get toolCompactTakesASummaryObject;

  /// No description provided for @theBrowserBlockedTheSignIn.
  ///
  /// In en, this message translates to:
  /// **'The browser blocked the sign-in window. Allow popups for this site and try again.'**
  String get theBrowserBlockedTheSignIn;

  /// No description provided for @signInWasCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get signInWasCancelled;

  /// No description provided for @signInTookTooLongTry.
  ///
  /// In en, this message translates to:
  /// **'Sign-in took too long. Try again.'**
  String get signInTookTooLongTry;

  /// No description provided for @finishSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in'**
  String get finishSigningIn;

  /// No description provided for @signInInTheBrowserWhen.
  ///
  /// In en, this message translates to:
  /// **'Sign in in the browser. When it lands on a page that says it is finishing sign-in, copy that page\'\'s address and paste it here.'**
  String get signInInTheBrowserWhen;

  /// No description provided for @addressAfterSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Address after signing in'**
  String get addressAfterSigningIn;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @thatAddressAnsweredNotFoundCheck.
  ///
  /// In en, this message translates to:
  /// **'That address answered “not found”. Check the path: most servers end in /mcp.'**
  String get thatAddressAnsweredNotFoundCheck;

  /// No description provided for @thatAddressRedirectsSomewhereElsePaste.
  ///
  /// In en, this message translates to:
  /// **'That address redirects somewhere else. Paste the final address.'**
  String get thatAddressRedirectsSomewhereElsePaste;

  /// No description provided for @thatAddressAnsweredButNotAs.
  ///
  /// In en, this message translates to:
  /// **'That address answered, but not as an MCP server. Check that it is the server’s MCP endpoint.'**
  String get thatAddressAnsweredButNotAs;

  /// No description provided for @theServerCouldNotBeReached.
  ///
  /// In en, this message translates to:
  /// **'The server could not be reached from here. Check the address, and that it is on the public internet.'**
  String get theServerCouldNotBeReached;

  /// No description provided for @signInWasCancelledSoWas.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled, so {name} was not added.'**
  String signInWasCancelledSoWas(Object name);

  /// No description provided for @checkingTheServer.
  ///
  /// In en, this message translates to:
  /// **'Checking the server…'**
  String get checkingTheServer;

  /// No description provided for @wasAddedSignInToIt.
  ///
  /// In en, this message translates to:
  /// **'{name} was added. Sign in to it from the space’s apps to use it.'**
  String wasAddedSignInToIt(Object name);

  /// No description provided for @appsGiveThisSpaceSAgents.
  ///
  /// In en, this message translates to:
  /// **'Apps give this space’s agents and people new abilities. Search the directory, and one that runs with your own account asks you to sign in at its own website, once.'**
  String get appsGiveThisSpaceSAgents;

  /// No description provided for @findAnApp.
  ///
  /// In en, this message translates to:
  /// **'Find an app'**
  String get findAnApp;

  /// No description provided for @onThisNode.
  ///
  /// In en, this message translates to:
  /// **'On this node'**
  String get onThisNode;

  /// No description provided for @everyAvailableAppIsAlreadyHere.
  ///
  /// In en, this message translates to:
  /// **'Every available app is already here.'**
  String get everyAvailableAppIsAlreadyHere;

  /// No description provided for @signInWithYourOwnAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your own account'**
  String get signInWithYourOwnAccount;

  /// No description provided for @readyToUse.
  ///
  /// In en, this message translates to:
  /// **'Ready to use'**
  String get readyToUse;

  /// No description provided for @orConnectAnMcpServerBy.
  ///
  /// In en, this message translates to:
  /// **'Or connect an MCP server by its address'**
  String get orConnectAnMcpServerBy;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @addServer.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get addServer;

  /// No description provided for @connectYour.
  ///
  /// In en, this message translates to:
  /// **'Connect your {label}'**
  String connectYour(Object label);

  /// No description provided for @signInToInYourBrowser.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {name} in your browser, then come back.'**
  String signInToInYourBrowser(Object name);

  /// No description provided for @reconnect2.
  ///
  /// In en, this message translates to:
  /// **'Reconnect {name}'**
  String reconnect2(Object name);

  /// No description provided for @connect3.
  ///
  /// In en, this message translates to:
  /// **'Connect {name}'**
  String connect3(Object name);

  /// No description provided for @eachPersonConnectsTheirOwnAccount.
  ///
  /// In en, this message translates to:
  /// **'Each person connects their own {name} account. Agents and you then use it in this project as you.'**
  String eachPersonConnectsTheirOwnAccount(Object name);

  /// No description provided for @thisProviderNeedsAnOauthClient.
  ///
  /// In en, this message translates to:
  /// **'This provider needs an OAuth client you create. Give it this redirect address, then paste the client id.'**
  String get thisProviderNeedsAnOauthClient;

  /// No description provided for @copyRedirectAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy redirect address'**
  String get copyRedirectAddress;

  /// No description provided for @clientSecretIfItHasOne.
  ///
  /// In en, this message translates to:
  /// **'Client secret (if it has one)'**
  String get clientSecretIfItHasOne;

  /// No description provided for @signInWith.
  ///
  /// In en, this message translates to:
  /// **'Sign in with {name}'**
  String signInWith(Object name);

  /// No description provided for @useAKeyOrTokenInstead.
  ///
  /// In en, this message translates to:
  /// **'Use a key or token instead'**
  String get useAKeyOrTokenInstead;

  /// No description provided for @useTheLoginGaveYou.
  ///
  /// In en, this message translates to:
  /// **'Use the login {name} gave you.'**
  String useTheLoginGaveYou(Object name);

  /// No description provided for @thisAppHasNoSignIn.
  ///
  /// In en, this message translates to:
  /// **'This app has no sign-in page: it takes a key from its settings.'**
  String get thisAppHasNoSignIn;

  /// No description provided for @itIsCheckedWithTheApp.
  ///
  /// In en, this message translates to:
  /// **'It is checked with the app, then kept encrypted on the node, for your account only.'**
  String get itIsCheckedWithTheApp;

  /// No description provided for @headerOptional.
  ///
  /// In en, this message translates to:
  /// **'Header (optional)'**
  String get headerOptional;

  /// No description provided for @authorization.
  ///
  /// In en, this message translates to:
  /// **'Authorization'**
  String get authorization;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @signInInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign in instead'**
  String get signInInstead;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @signedInTo.
  ///
  /// In en, this message translates to:
  /// **'Signed in to {name}'**
  String signedInTo(Object name);

  /// No description provided for @needsNoSignIn.
  ///
  /// In en, this message translates to:
  /// **'{name} needs no sign-in'**
  String needsNoSignIn(Object name);

  /// No description provided for @signInTo2.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {name}'**
  String signInTo2(Object name);

  /// No description provided for @useAnotherAccount.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get useAnotherAccount;

  /// No description provided for @youSignInAtSOwn.
  ///
  /// In en, this message translates to:
  /// **'You sign in at {name}’s own website. Nothing you sign in with is shown to the agents or kept in the chat.'**
  String youSignInAtSOwn(Object name);

  /// No description provided for @waitingForSignIn.
  ///
  /// In en, this message translates to:
  /// **'Waiting for sign-in…'**
  String get waitingForSignIn;

  /// No description provided for @viewOnGlama.
  ///
  /// In en, this message translates to:
  /// **'View on Glama'**
  String get viewOnGlama;

  /// No description provided for @thisProviderNeedsAnOauthClient2.
  ///
  /// In en, this message translates to:
  /// **'This provider needs an OAuth client you create.'**
  String get thisProviderNeedsAnOauthClient2;

  /// No description provided for @theProvider.
  ///
  /// In en, this message translates to:
  /// **'the provider'**
  String get theProvider;

  /// No description provided for @thatAppAnsweredButNotAs.
  ///
  /// In en, this message translates to:
  /// **'That app answered, but not as an MCP server. It may have moved: try another.'**
  String get thatAppAnsweredButNotAs;

  /// No description provided for @theMcpDirectoryCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The MCP directory could not be reached just now.'**
  String get theMcpDirectoryCouldNotBe;

  /// No description provided for @theMcpDirectoryIsNotSet.
  ///
  /// In en, this message translates to:
  /// **'The MCP directory is not set up on this node yet. An administrator adds a Glama API key. You can still connect an app by its address below.'**
  String get theMcpDirectoryIsNotSet;

  /// No description provided for @searchAppsGithubTicketsPayments.
  ///
  /// In en, this message translates to:
  /// **'Search apps (GitHub, tickets, payments…)'**
  String get searchAppsGithubTicketsPayments;

  /// No description provided for @nothingIsListedForThisFilter.
  ///
  /// In en, this message translates to:
  /// **'Nothing is listed for this filter.'**
  String get nothingIsListedForThisFilter;

  /// No description provided for @noMatchingAppsTryADifferent.
  ///
  /// In en, this message translates to:
  /// **'No matching apps. Try a different word, or connect the app by its address below.'**
  String get noMatchingAppsTryADifferent;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @promoted.
  ///
  /// In en, this message translates to:
  /// **'Promoted'**
  String get promoted;

  /// No description provided for @added2.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added2;

  /// No description provided for @whatItCanDo.
  ///
  /// In en, this message translates to:
  /// **'What it can do'**
  String get whatItCanDo;

  /// No description provided for @andMore.
  ///
  /// In en, this message translates to:
  /// **'and {more} more'**
  String andMore(Object more);

  /// No description provided for @toolQuality.
  ///
  /// In en, this message translates to:
  /// **'Tool quality {qualityLabel}'**
  String toolQuality(Object qualityLabel);

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @youSignInWithYourOwn.
  ///
  /// In en, this message translates to:
  /// **'You sign in with your own account at the app’s own website.'**
  String get youSignInWithYourOwn;

  /// No description provided for @itNeedsAnApiKeyFrom.
  ///
  /// In en, this message translates to:
  /// **'It needs an API key from the app. You paste it once.'**
  String get itNeedsAnApiKeyFrom;

  /// No description provided for @itNeedsAUsernameAndPassword.
  ///
  /// In en, this message translates to:
  /// **'It needs a username and password from the app. You enter them once.'**
  String get itNeedsAUsernameAndPassword;

  /// No description provided for @noSignInItWorksAs.
  ///
  /// In en, this message translates to:
  /// **'No sign-in: it works as soon as it is added.'**
  String get noSignInItWorksAs;

  /// No description provided for @notAnsweringLately.
  ///
  /// In en, this message translates to:
  /// **'Not answering lately'**
  String get notAnsweringLately;

  /// No description provided for @noSignIn.
  ///
  /// In en, this message translates to:
  /// **'No sign-in'**
  String get noSignIn;

  /// No description provided for @theToolReportedAnError.
  ///
  /// In en, this message translates to:
  /// **'the tool reported an error'**
  String get theToolReportedAnError;

  /// No description provided for @widget.
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widget;

  /// No description provided for @buddyBrainByAvatarSkin.
  ///
  /// In en, this message translates to:
  /// **'buddy.brain.by.{userId}.avatar.skin'**
  String buddyBrainByAvatarSkin(Object userId);

  /// No description provided for @buddyBrainByAvatarHair.
  ///
  /// In en, this message translates to:
  /// **'buddy.brain.by.{userId}.avatar.hair'**
  String buddyBrainByAvatarHair(Object userId);

  /// No description provided for @buddyBrainByAvatarAccent.
  ///
  /// In en, this message translates to:
  /// **'buddy.brain.by.{userId}.avatar.accent'**
  String buddyBrainByAvatarAccent(Object userId);

  /// No description provided for @crop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get crop;

  /// No description provided for @waves.
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get waves;

  /// No description provided for @fluff.
  ///
  /// In en, this message translates to:
  /// **'Fluff'**
  String get fluff;

  /// No description provided for @sweep.
  ///
  /// In en, this message translates to:
  /// **'Sweep'**
  String get sweep;

  /// No description provided for @silver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get silver;

  /// No description provided for @closeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Close avatar'**
  String get closeAvatar;

  /// No description provided for @n3dCompanionLook.
  ///
  /// In en, this message translates to:
  /// **'3D companion look'**
  String get n3dCompanionLook;

  /// No description provided for @n3dAgentLook.
  ///
  /// In en, this message translates to:
  /// **'3D agent look'**
  String get n3dAgentLook;

  /// No description provided for @softClayStyleKeptOnThis.
  ///
  /// In en, this message translates to:
  /// **'Soft clay style — kept on this device.'**
  String get softClayStyleKeptOnThis;

  /// No description provided for @personal3dLookOnlyYouSee.
  ///
  /// In en, this message translates to:
  /// **'Personal 3D look — only you see this.'**
  String get personal3dLookOnlyYouSee;

  /// No description provided for @skin.
  ///
  /// In en, this message translates to:
  /// **'Skin'**
  String get skin;

  /// No description provided for @hair.
  ///
  /// In en, this message translates to:
  /// **'Hair'**
  String get hair;

  /// No description provided for @accent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get accent;

  /// No description provided for @couldNotOpenDecillionAssistant.
  ///
  /// In en, this message translates to:
  /// **'Could not open Decillion assistant: {e}'**
  String couldNotOpenDecillionAssistant(Object e);

  /// No description provided for @decillionAssistant.
  ///
  /// In en, this message translates to:
  /// **'Decillion assistant'**
  String get decillionAssistant;

  /// No description provided for @couldNotLoadSpaces.
  ///
  /// In en, this message translates to:
  /// **'Could not load spaces'**
  String get couldNotLoadSpaces;

  /// No description provided for @yourDesk.
  ///
  /// In en, this message translates to:
  /// **'Your desk'**
  String get yourDesk;

  /// No description provided for @openTheToolboxAndPlaceA.
  ///
  /// In en, this message translates to:
  /// **'Open the toolbox and place a pinned window from any space. Drag it anywhere on this desk.'**
  String get openTheToolboxAndPlaceA;

  /// No description provided for @toolbox.
  ///
  /// In en, this message translates to:
  /// **'Toolbox'**
  String get toolbox;

  /// No description provided for @placedWindowsShowUpHere.
  ///
  /// In en, this message translates to:
  /// **'Placed windows show up here'**
  String get placedWindowsShowUpHere;

  /// No description provided for @pinnedWindowsFromEverySpaceAnd.
  ///
  /// In en, this message translates to:
  /// **'Pinned windows from every space and room'**
  String get pinnedWindowsFromEverySpaceAnd;

  /// No description provided for @searchPinsAndSpaces.
  ///
  /// In en, this message translates to:
  /// **'Search pins and spaces'**
  String get searchPinsAndSpaces;

  /// No description provided for @noSpacesYet.
  ///
  /// In en, this message translates to:
  /// **'No spaces yet'**
  String get noSpacesYet;

  /// No description provided for @lookingForPinnedWindows.
  ///
  /// In en, this message translates to:
  /// **'Looking for pinned windows…'**
  String get lookingForPinnedWindows;

  /// No description provided for @noPinnedWindows.
  ///
  /// In en, this message translates to:
  /// **'No pinned windows'**
  String get noPinnedWindows;

  /// No description provided for @open3.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String open3(Object name);

  /// No description provided for @addWidget.
  ///
  /// In en, this message translates to:
  /// **'Add widget'**
  String get addWidget;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @onYourDesk.
  ///
  /// In en, this message translates to:
  /// **'On your desk'**
  String get onYourDesk;

  /// No description provided for @openImage.
  ///
  /// In en, this message translates to:
  /// **'Open image'**
  String get openImage;

  /// No description provided for @shareYourAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Share your analysis…'**
  String get shareYourAnalysis;

  /// No description provided for @postPublished.
  ///
  /// In en, this message translates to:
  /// **'Post published'**
  String get postPublished;

  /// No description provided for @failedToPublish.
  ///
  /// In en, this message translates to:
  /// **'Failed to publish'**
  String get failedToPublish;

  /// No description provided for @newPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get newPost;

  /// No description provided for @couldNotOpenDecillionAssistant2.
  ///
  /// In en, this message translates to:
  /// **'Could not open Decillion assistant'**
  String get couldNotOpenDecillionAssistant2;

  /// No description provided for @couldNotOpenDecillionAssistant3.
  ///
  /// In en, this message translates to:
  /// **'Could not open Decillion assistant: {buddyError}'**
  String couldNotOpenDecillionAssistant3(Object buddyError);

  /// No description provided for @nothingHereYetFollowPeopleOr.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet — follow people or join spaces to fill your feed.'**
  String get nothingHereYetFollowPeopleOr;

  /// No description provided for @searchPeopleAgentsPosts.
  ///
  /// In en, this message translates to:
  /// **'Search people, agents, posts…'**
  String get searchPeopleAgentsPosts;

  /// No description provided for @peopleAgentsYourSpaces.
  ///
  /// In en, this message translates to:
  /// **'People, agents & your spaces'**
  String get peopleAgentsYourSpaces;

  /// No description provided for @tryADifferentSearchOrTab.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or tab'**
  String get tryADifferentSearchOrTab;

  /// No description provided for @couldNotPostYourComment.
  ///
  /// In en, this message translates to:
  /// **'Could not post your comment: {e}'**
  String couldNotPostYourComment(Object e);

  /// No description provided for @deleteThisComment.
  ///
  /// In en, this message translates to:
  /// **'Delete this comment?'**
  String get deleteThisComment;

  /// No description provided for @itIsRemovedForEveryone.
  ///
  /// In en, this message translates to:
  /// **'It is removed for everyone.'**
  String get itIsRemovedForEveryone;

  /// No description provided for @couldNotDeleteTheComment.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the comment: {e}'**
  String couldNotDeleteTheComment(Object e);

  /// No description provided for @thanksTheAdminsWillReviewThis.
  ///
  /// In en, this message translates to:
  /// **'Thanks — the admins will review this comment'**
  String get thanksTheAdminsWillReviewThis;

  /// No description provided for @couldNotReportTheComment.
  ///
  /// In en, this message translates to:
  /// **'Could not report the comment: {e}'**
  String couldNotReportTheComment(Object e);

  /// No description provided for @commentCopied.
  ///
  /// In en, this message translates to:
  /// **'Comment copied'**
  String get commentCopied;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @commentsCouldNotBeLoaded.
  ///
  /// In en, this message translates to:
  /// **'Comments could not be loaded'**
  String get commentsCouldNotBeLoaded;

  /// No description provided for @checkYourConnectionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get checkYourConnectionAndTryAgain;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet'**
  String get noCommentsYet;

  /// No description provided for @startTheConversationBeTheFirst.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation — be the first to reply.'**
  String get startTheConversationBeTheFirst;

  /// No description provided for @writeAComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get writeAComment;

  /// No description provided for @signInToComment.
  ///
  /// In en, this message translates to:
  /// **'Sign in to comment'**
  String get signInToComment;

  /// No description provided for @addAComment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment…'**
  String get addAComment;

  /// No description provided for @postComment.
  ///
  /// In en, this message translates to:
  /// **'Post comment'**
  String get postComment;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @unlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get unlike;

  /// No description provided for @commentOptions.
  ///
  /// In en, this message translates to:
  /// **'Comment options'**
  String get commentOptions;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyText;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get deleteComment;

  /// No description provided for @reportComment.
  ///
  /// In en, this message translates to:
  /// **'Report comment'**
  String get reportComment;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @createAPost.
  ///
  /// In en, this message translates to:
  /// **'Create a post'**
  String get createAPost;

  /// No description provided for @writeYourMessage.
  ///
  /// In en, this message translates to:
  /// **'Write your message…'**
  String get writeYourMessage;

  /// No description provided for @sendToChat.
  ///
  /// In en, this message translates to:
  /// **'Send to chat'**
  String get sendToChat;

  /// No description provided for @livePreview.
  ///
  /// In en, this message translates to:
  /// **'LIVE PREVIEW'**
  String get livePreview;

  /// No description provided for @markdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get markdown;

  /// No description provided for @markdownForThoseWhoPreferWriting.
  ///
  /// In en, this message translates to:
  /// **'Markdown, for those who prefer writing it…'**
  String get markdownForThoseWhoPreferWriting;

  /// No description provided for @switchBackToDesignToEdit.
  ///
  /// In en, this message translates to:
  /// **'Switch back to Design to edit each element with its own controls.'**
  String get switchBackToDesignToEdit;

  /// No description provided for @overTheLimit.
  ///
  /// In en, this message translates to:
  /// **'{value} over the limit'**
  String overTheLimit(Object value);

  /// No description provided for @boldCtrlB.
  ///
  /// In en, this message translates to:
  /// **'Bold (Ctrl+B)'**
  String get boldCtrlB;

  /// No description provided for @italicCtrlI.
  ///
  /// In en, this message translates to:
  /// **'Italic (Ctrl+I)'**
  String get italicCtrlI;

  /// No description provided for @strikethrough.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get strikethrough;

  /// No description provided for @inlineCode.
  ///
  /// In en, this message translates to:
  /// **'Inline code'**
  String get inlineCode;

  /// No description provided for @mention.
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get mention;

  /// No description provided for @selectTextThenFormatIt.
  ///
  /// In en, this message translates to:
  /// **'Select text, then format it'**
  String get selectTextThenFormatIt;

  /// No description provided for @plainText.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get plainText;

  /// No description provided for @writeSomething.
  ///
  /// In en, this message translates to:
  /// **'Write something…'**
  String get writeSomething;

  /// No description provided for @heading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get heading;

  /// No description provided for @aQuoteWorthSharing.
  ///
  /// In en, this message translates to:
  /// **'A quote worth sharing'**
  String get aQuoteWorthSharing;

  /// No description provided for @removeBlock.
  ///
  /// In en, this message translates to:
  /// **'Remove block'**
  String get removeBlock;

  /// No description provided for @blockActions.
  ///
  /// In en, this message translates to:
  /// **'Block actions'**
  String get blockActions;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @turnInto.
  ///
  /// In en, this message translates to:
  /// **'Turn into {toLowerCase}'**
  String turnInto(Object toLowerCase);

  /// No description provided for @listItem.
  ///
  /// In en, this message translates to:
  /// **'List item'**
  String get listItem;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItem;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @column.
  ///
  /// In en, this message translates to:
  /// **'Column {value}'**
  String column(Object value);

  /// No description provided for @removeColumn.
  ///
  /// In en, this message translates to:
  /// **'Remove column'**
  String get removeColumn;

  /// No description provided for @removeRow.
  ///
  /// In en, this message translates to:
  /// **'Remove row'**
  String get removeRow;

  /// No description provided for @addRow.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get addRow;

  /// No description provided for @addColumn.
  ///
  /// In en, this message translates to:
  /// **'Add column'**
  String get addColumn;

  /// No description provided for @notANumber.
  ///
  /// In en, this message translates to:
  /// **'Not a number'**
  String get notANumber;

  /// No description provided for @removePoint.
  ///
  /// In en, this message translates to:
  /// **'Remove point'**
  String get removePoint;

  /// No description provided for @addPoint.
  ///
  /// In en, this message translates to:
  /// **'Add point'**
  String get addPoint;

  /// No description provided for @enterAFullWebAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a full web address'**
  String get enterAFullWebAddress;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @pasteAWebAddressOnPublish.
  ///
  /// In en, this message translates to:
  /// **'Paste a web address. On publish it is saved on Buddy and readers load it from here, not the original link.'**
  String get pasteAWebAddressOnPublish;

  /// No description provided for @agentName.
  ///
  /// In en, this message translates to:
  /// **'Agent name'**
  String get agentName;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'App name'**
  String get appName;

  /// No description provided for @about2.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about2;

  /// No description provided for @yourDesignShowsHereAsYou.
  ///
  /// In en, this message translates to:
  /// **'Your design shows here as you build it.'**
  String get yourDesignShowsHereAsYou;

  /// No description provided for @addALink.
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get addALink;

  /// No description provided for @whatReadersSee.
  ///
  /// In en, this message translates to:
  /// **'What readers see'**
  String get whatReadersSee;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @addLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get addLink;

  /// No description provided for @sharedToPlaces.
  ///
  /// In en, this message translates to:
  /// **'Shared to {done} places'**
  String sharedToPlaces(Object done);

  /// No description provided for @couldNotShareThePost.
  ///
  /// In en, this message translates to:
  /// **'Could not share the post'**
  String get couldNotShareThePost;

  /// No description provided for @sharedToFailed.
  ///
  /// In en, this message translates to:
  /// **'Shared to {done}; {failed} failed'**
  String sharedToFailed(Object done, Object failed);

  /// No description provided for @textCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get textCopied;

  /// No description provided for @publicFeed.
  ///
  /// In en, this message translates to:
  /// **'public feed'**
  String get publicFeed;

  /// No description provided for @sharePost.
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get sharePost;

  /// No description provided for @shareVia.
  ///
  /// In en, this message translates to:
  /// **'Share via…'**
  String get shareVia;

  /// No description provided for @searchSpacesAndChats.
  ///
  /// In en, this message translates to:
  /// **'Search spaces and chats'**
  String get searchSpacesAndChats;

  /// No description provided for @repostToAFeed.
  ///
  /// In en, this message translates to:
  /// **'Repost to a feed'**
  String get repostToAFeed;

  /// No description provided for @publicFeed2.
  ///
  /// In en, this message translates to:
  /// **'Public feed'**
  String get publicFeed2;

  /// No description provided for @sendToAChat.
  ///
  /// In en, this message translates to:
  /// **'Send to a chat'**
  String get sendToAChat;

  /// No description provided for @yourChatsCouldNotBeLoaded.
  ///
  /// In en, this message translates to:
  /// **'Your chats could not be loaded.'**
  String get yourChatsCouldNotBeLoaded;

  /// No description provided for @noChatsToSendToYet.
  ///
  /// In en, this message translates to:
  /// **'No chats to send to yet.'**
  String get noChatsToSendToYet;

  /// No description provided for @pickFeedsOrChatsToShare.
  ///
  /// In en, this message translates to:
  /// **'Pick feeds or chats to share to'**
  String get pickFeedsOrChatsToShare;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareTo.
  ///
  /// In en, this message translates to:
  /// **'Share to {selected}'**
  String shareTo(Object selected);

  /// No description provided for @aPost2.
  ///
  /// In en, this message translates to:
  /// **'A post'**
  String get aPost2;

  /// No description provided for @deleteThisPost.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get deleteThisPost;

  /// No description provided for @itDisappearsFromEveryFeedIt.
  ///
  /// In en, this message translates to:
  /// **'It disappears from every feed it is in. Posts others shared from it keep their copy.'**
  String get itDisappearsFromEveryFeedIt;

  /// No description provided for @reportPost.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get reportPost;

  /// No description provided for @theNodeSAdminsReviewEvery.
  ///
  /// In en, this message translates to:
  /// **'The node\'\'s admins review every report. The author is not told who reported them.'**
  String get theNodeSAdminsReviewEvery;

  /// No description provided for @detailsOptional.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get detailsOptional;

  /// No description provided for @anythingThatHelpsTheAdminsDecide.
  ///
  /// In en, this message translates to:
  /// **'Anything that helps the admins decide'**
  String get anythingThatHelpsTheAdminsDecide;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @onBuddy3.
  ///
  /// In en, this message translates to:
  /// **'{byline} on Buddy:\n\n{text}'**
  String onBuddy3(Object byline, Object text);

  /// No description provided for @aPostOnBuddy.
  ///
  /// In en, this message translates to:
  /// **'A post on Buddy'**
  String get aPostOnBuddy;

  /// No description provided for @sharingIsNotAvailableHereThe2.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available here; the post was copied'**
  String get sharingIsNotAvailableHereThe2;

  /// No description provided for @bulletList.
  ///
  /// In en, this message translates to:
  /// **'Bullet list'**
  String get bulletList;

  /// No description provided for @numberedList.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get numberedList;

  /// No description provided for @quote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get quote;

  /// No description provided for @table.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get table;

  /// No description provided for @infoCard.
  ///
  /// In en, this message translates to:
  /// **'Info card'**
  String get infoCard;

  /// No description provided for @divider.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get divider;

  /// No description provided for @customMarkup.
  ///
  /// In en, this message translates to:
  /// **'Custom markup'**
  String get customMarkup;

  /// No description provided for @editPost.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get editPost;

  /// No description provided for @postUpdated.
  ///
  /// In en, this message translates to:
  /// **'Post updated'**
  String get postUpdated;

  /// No description provided for @couldNotUpdateThePost.
  ///
  /// In en, this message translates to:
  /// **'Could not update the post: {e}'**
  String couldNotUpdateThePost(Object e);

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get postDeleted;

  /// No description provided for @couldNotDeleteThePost.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the post: {e}'**
  String couldNotDeleteThePost(Object e);

  /// No description provided for @thanksTheAdminsWillReviewThis2.
  ///
  /// In en, this message translates to:
  /// **'Thanks — the admins will review this post'**
  String get thanksTheAdminsWillReviewThis2;

  /// No description provided for @couldNotReportThePost.
  ///
  /// In en, this message translates to:
  /// **'Could not report the post: {e}'**
  String couldNotReportThePost(Object e);

  /// No description provided for @shareToFeedsChatsOrOther.
  ///
  /// In en, this message translates to:
  /// **'Share to feeds, chats or other apps'**
  String get shareToFeedsChatsOrOther;

  /// No description provided for @share2.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get share2;

  /// No description provided for @shareToOtherApps.
  ///
  /// In en, this message translates to:
  /// **'Share to other apps'**
  String get shareToOtherApps;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// No description provided for @mediaFromAnotherSiteIsNot.
  ///
  /// In en, this message translates to:
  /// **'Media from another site is not loaded here'**
  String get mediaFromAnotherSiteIsNot;

  /// No description provided for @image2.
  ///
  /// In en, this message translates to:
  /// **'Image · {raw}'**
  String image2(Object raw);

  /// No description provided for @aPost3.
  ///
  /// In en, this message translates to:
  /// **'a post'**
  String get aPost3;

  /// No description provided for @forwardedFrom2.
  ///
  /// In en, this message translates to:
  /// **'Forwarded from '**
  String get forwardedFrom2;

  /// No description provided for @closeReport.
  ///
  /// In en, this message translates to:
  /// **'Close report'**
  String get closeReport;

  /// No description provided for @reportedTheAdminsWillTakeA.
  ///
  /// In en, this message translates to:
  /// **'Reported. The admins will take a look.'**
  String get reportedTheAdminsWillTakeA;

  /// No description provided for @couldNotReport.
  ///
  /// In en, this message translates to:
  /// **'Could not report: {e}'**
  String couldNotReport(Object e);

  /// No description provided for @theNodeSAdminsWillSee.
  ///
  /// In en, this message translates to:
  /// **'The node\'\'s admins will see the latest messages of this chat.'**
  String get theNodeSAdminsWillSee;

  /// No description provided for @theNodeSAdminsWillSee2.
  ///
  /// In en, this message translates to:
  /// **'The node\'\'s admins will see this message and the ones before it.'**
  String get theNodeSAdminsWillSee2;

  /// No description provided for @anythingToAddOptional.
  ///
  /// In en, this message translates to:
  /// **'Anything to add (optional)'**
  String get anythingToAddOptional;

  /// No description provided for @reportThisChat.
  ///
  /// In en, this message translates to:
  /// **'Report this chat'**
  String get reportThisChat;

  /// No description provided for @reportThisMessage.
  ///
  /// In en, this message translates to:
  /// **'Report this message'**
  String get reportThisMessage;

  /// No description provided for @chatsList.
  ///
  /// In en, this message translates to:
  /// **'chats list'**
  String get chatsList;

  /// No description provided for @selectAChat.
  ///
  /// In en, this message translates to:
  /// **'Select a chat'**
  String get selectAChat;

  /// No description provided for @yourPersonalSandbox.
  ///
  /// In en, this message translates to:
  /// **'Your personal sandbox'**
  String get yourPersonalSandbox;

  /// No description provided for @appResultsAndYourComputerOpen.
  ///
  /// In en, this message translates to:
  /// **'App results and your computer open here. This desk is yours in this chat.'**
  String get appResultsAndYourComputerOpen;

  /// No description provided for @closeRoom.
  ///
  /// In en, this message translates to:
  /// **'Close room'**
  String get closeRoom;

  /// No description provided for @couldNotAddAgent.
  ///
  /// In en, this message translates to:
  /// **'Could not add agent: {e}'**
  String couldNotAddAgent(Object e);

  /// No description provided for @theOtherParticipantCannotBeRemoved.
  ///
  /// In en, this message translates to:
  /// **'The other participant cannot be removed from this chat.'**
  String get theOtherParticipantCannotBeRemoved;

  /// No description provided for @couldNotRemove2.
  ///
  /// In en, this message translates to:
  /// **'Could not remove: {e}'**
  String couldNotRemove2(Object e);

  /// No description provided for @noOtherAgentsAreAvailableCreate.
  ///
  /// In en, this message translates to:
  /// **'No other agents are available. Create one in My bots or install from the market.'**
  String get noOtherAgentsAreAvailableCreate;

  /// No description provided for @agentsYouAddHereAreYours.
  ///
  /// In en, this message translates to:
  /// **'Agents you add here are yours in this chat and use your personal sandbox.'**
  String get agentsYouAddHereAreYours;

  /// No description provided for @appsYouInstallHereAreScoped.
  ///
  /// In en, this message translates to:
  /// **'Apps you install here are scoped to this chat in your personal sandbox.'**
  String get appsYouInstallHereAreScoped;

  /// No description provided for @closeFile.
  ///
  /// In en, this message translates to:
  /// **'Close file'**
  String get closeFile;

  /// No description provided for @nothingHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHereYet;

  /// No description provided for @filesSharedInThisChatShow.
  ///
  /// In en, this message translates to:
  /// **'Files shared in this chat show up in these tabs.'**
  String get filesSharedInThisChatShow;

  /// No description provided for @closeChat.
  ///
  /// In en, this message translates to:
  /// **'Close chat'**
  String get closeChat;

  /// No description provided for @pinnedToTheTopOfYour.
  ///
  /// In en, this message translates to:
  /// **'Pinned to the top of your chats'**
  String get pinnedToTheTopOfYour;

  /// No description provided for @unpinned.
  ///
  /// In en, this message translates to:
  /// **'Unpinned'**
  String get unpinned;

  /// No description provided for @couldNotPin.
  ///
  /// In en, this message translates to:
  /// **'Could not pin: {e}'**
  String couldNotPin(Object e);

  /// No description provided for @deleteThisChat.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat?'**
  String get deleteThisChat;

  /// No description provided for @yourNotesWithTheDecillionAssistant.
  ///
  /// In en, this message translates to:
  /// **'Your notes with the Decillion assistant are removed for you.'**
  String get yourNotesWithTheDecillionAssistant;

  /// No description provided for @itIsDeletedForYouOnly.
  ///
  /// In en, this message translates to:
  /// **'It is deleted for you only; {title} keeps their copy. It comes back if a new message arrives.'**
  String itIsDeletedForYouOnly(Object title);

  /// No description provided for @couldNotDeleteTheChat.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the chat: {e}'**
  String couldNotDeleteTheChat(Object e);

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block {title}?'**
  String block(Object title);

  /// No description provided for @neitherOfYouCanWriteIn.
  ///
  /// In en, this message translates to:
  /// **'Neither of you can write in this chat until you unblock it.'**
  String get neitherOfYouCanWriteIn;

  /// No description provided for @block2.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block2;

  /// No description provided for @couldNot.
  ///
  /// In en, this message translates to:
  /// **'Could not {value}: {e}'**
  String couldNot(Object value, Object e);

  /// No description provided for @chatOptions.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatOptions;

  /// No description provided for @unpinChat.
  ///
  /// In en, this message translates to:
  /// **'Unpin chat'**
  String get unpinChat;

  /// No description provided for @pinChat.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get pinChat;

  /// No description provided for @deleteChatForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete chat for me'**
  String get deleteChatForMe;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @reportChat.
  ///
  /// In en, this message translates to:
  /// **'Report chat'**
  String get reportChat;

  /// No description provided for @voiceCall.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get voiceCall;

  /// No description provided for @videoCall.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get videoCall;

  /// No description provided for @couldNotAdd.
  ///
  /// In en, this message translates to:
  /// **'Could not add: {e}'**
  String couldNotAdd(Object e);

  /// No description provided for @closeVoiceCall.
  ///
  /// In en, this message translates to:
  /// **'Close voice call'**
  String get closeVoiceCall;

  /// No description provided for @directChat2.
  ///
  /// In en, this message translates to:
  /// **'{handle} · Direct chat'**
  String directChat2(Object handle);

  /// No description provided for @youBlockedThisChatUnblockIt.
  ///
  /// In en, this message translates to:
  /// **'You blocked this chat. Unblock it from the menu to write.'**
  String get youBlockedThisChatUnblockIt;

  /// No description provided for @youCanTReplyToThis.
  ///
  /// In en, this message translates to:
  /// **'You can\'\'t reply to this chat.'**
  String get youCanTReplyToThis;

  /// No description provided for @messageDecillionAssistant.
  ///
  /// In en, this message translates to:
  /// **'Message Decillion assistant…'**
  String get messageDecillionAssistant;

  /// No description provided for @message4.
  ///
  /// In en, this message translates to:
  /// **'Message {title}…'**
  String message4(Object title);

  /// No description provided for @yourPersonalAssistant.
  ///
  /// In en, this message translates to:
  /// **'Your personal assistant'**
  String get yourPersonalAssistant;

  /// No description provided for @backToChats.
  ///
  /// In en, this message translates to:
  /// **'Back to chats'**
  String get backToChats;

  /// No description provided for @hideNavigation.
  ///
  /// In en, this message translates to:
  /// **'Hide navigation'**
  String get hideNavigation;

  /// No description provided for @showNavigation.
  ///
  /// In en, this message translates to:
  /// **'Show navigation'**
  String get showNavigation;

  /// No description provided for @endVoiceCall.
  ///
  /// In en, this message translates to:
  /// **'End voice call'**
  String get endVoiceCall;

  /// No description provided for @interrupt.
  ///
  /// In en, this message translates to:
  /// **'Interrupt'**
  String get interrupt;

  /// No description provided for @talk.
  ///
  /// In en, this message translates to:
  /// **'Talk'**
  String get talk;

  /// No description provided for @answered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get answered;

  /// No description provided for @questionsPeopleAndAgentsAreWaiting.
  ///
  /// In en, this message translates to:
  /// **'Questions people and agents are waiting on you for'**
  String get questionsPeopleAndAgentsAreWaiting;

  /// No description provided for @noOpenRequests.
  ///
  /// In en, this message translates to:
  /// **'No open requests'**
  String get noOpenRequests;

  /// No description provided for @questionsPeopleAndAgentsAskYou.
  ///
  /// In en, this message translates to:
  /// **'Questions people and agents ask you will land here.'**
  String get questionsPeopleAndAgentsAskYou;

  /// No description provided for @noText.
  ///
  /// In en, this message translates to:
  /// **'(no text)'**
  String get noText;

  /// No description provided for @answerTheQuestion.
  ///
  /// In en, this message translates to:
  /// **'Answer the question'**
  String get answerTheQuestion;

  /// No description provided for @closeMessages.
  ///
  /// In en, this message translates to:
  /// **'Close messages'**
  String get closeMessages;

  /// No description provided for @markAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markAsRead;

  /// No description provided for @pinToTop.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get pinToTop;

  /// No description provided for @couldNotStartChat.
  ///
  /// In en, this message translates to:
  /// **'Could not start chat: {e}'**
  String couldNotStartChat(Object e);

  /// No description provided for @newMessengerGroup.
  ///
  /// In en, this message translates to:
  /// **'New messenger group'**
  String get newMessengerGroup;

  /// No description provided for @newSpace.
  ///
  /// In en, this message translates to:
  /// **'New space'**
  String get newSpace;

  /// No description provided for @newChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChat;

  /// No description provided for @couldNotLoadChats.
  ///
  /// In en, this message translates to:
  /// **'Could not load chats'**
  String get couldNotLoadChats;

  /// No description provided for @noMatchingChats.
  ///
  /// In en, this message translates to:
  /// **'No matching chats'**
  String get noMatchingChats;

  /// No description provided for @noRoomsYet2.
  ///
  /// In en, this message translates to:
  /// **'No rooms yet'**
  String get noRoomsYet2;

  /// No description provided for @noChatsYet.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get noChatsYet;

  /// No description provided for @projectsYouBelongToShowUp.
  ///
  /// In en, this message translates to:
  /// **'Projects you belong to show up here.'**
  String get projectsYouBelongToShowUp;

  /// No description provided for @startOneWithAPersonOr.
  ///
  /// In en, this message translates to:
  /// **'Start one with a person or an agent.'**
  String get startOneWithAPersonOr;

  /// No description provided for @peopleAgentsYourRooms.
  ///
  /// In en, this message translates to:
  /// **'People, agents & your rooms'**
  String get peopleAgentsYourRooms;

  /// No description provided for @personal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personal;

  /// No description provided for @hideRooms.
  ///
  /// In en, this message translates to:
  /// **'Hide rooms'**
  String get hideRooms;

  /// No description provided for @showRooms.
  ///
  /// In en, this message translates to:
  /// **'Show rooms'**
  String get showRooms;

  /// No description provided for @sayHi.
  ///
  /// In en, this message translates to:
  /// **'Say hi'**
  String get sayHi;

  /// No description provided for @agentIsWorking.
  ///
  /// In en, this message translates to:
  /// **'Agent is working…'**
  String get agentIsWorking;

  /// No description provided for @typing2.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get typing2;

  /// No description provided for @sayHello.
  ///
  /// In en, this message translates to:
  /// **'Say hello'**
  String get sayHello;

  /// No description provided for @n1QuestionIsWaiting.
  ///
  /// In en, this message translates to:
  /// **'1 question is waiting'**
  String get n1QuestionIsWaiting;

  /// No description provided for @questionsAreWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} questions are waiting'**
  String questionsAreWaiting(Object count);

  /// No description provided for @tapToAnswer.
  ///
  /// In en, this message translates to:
  /// **'Tap to answer'**
  String get tapToAnswer;

  /// No description provided for @searchPeopleAndAgentsByHandle.
  ///
  /// In en, this message translates to:
  /// **'Search people and agents by @handle'**
  String get searchPeopleAndAgentsByHandle;

  /// No description provided for @account2.
  ///
  /// In en, this message translates to:
  /// **'Account {raw}'**
  String account2(Object raw);

  /// No description provided for @startAChatWithThisAccount.
  ///
  /// In en, this message translates to:
  /// **'Start a chat with this account id'**
  String get startAChatWithThisAccount;

  /// No description provided for @yourAgents.
  ///
  /// In en, this message translates to:
  /// **'YOUR AGENTS'**
  String get yourAgents;

  /// No description provided for @nobodyFoundFor.
  ///
  /// In en, this message translates to:
  /// **'Nobody found for \"{raw}\".'**
  String nobodyFoundFor(Object raw);

  /// No description provided for @decillionAssistantIsThinking.
  ///
  /// In en, this message translates to:
  /// **'Decillion assistant is thinking…'**
  String get decillionAssistantIsThinking;

  /// No description provided for @decillionAssistantProposes.
  ///
  /// In en, this message translates to:
  /// **'Decillion assistant proposes'**
  String get decillionAssistantProposes;

  /// No description provided for @myTheme.
  ///
  /// In en, this message translates to:
  /// **'My theme'**
  String get myTheme;

  /// No description provided for @preview2.
  ///
  /// In en, this message translates to:
  /// **'Preview: {label} · {name}'**
  String preview2(Object label, Object name);

  /// No description provided for @themeStudio.
  ///
  /// In en, this message translates to:
  /// **'Theme Studio'**
  String get themeStudio;

  /// No description provided for @designLanguagesControlRecipesShellLayout.
  ///
  /// In en, this message translates to:
  /// **'Design languages · control recipes · shell layout'**
  String get designLanguagesControlRecipesShellLayout;

  /// No description provided for @controls.
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get controls;

  /// No description provided for @publishToStore.
  ///
  /// In en, this message translates to:
  /// **'Publish to Store'**
  String get publishToStore;

  /// No description provided for @submitForMarketplaceReview.
  ///
  /// In en, this message translates to:
  /// **'Submit for marketplace review'**
  String get submitForMarketplaceReview;

  /// No description provided for @previewOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Preview on device'**
  String get previewOnDevice;

  /// No description provided for @saveTheme.
  ///
  /// In en, this message translates to:
  /// **'Save theme'**
  String get saveTheme;

  /// No description provided for @startFromBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Start from builtin'**
  String get startFromBuiltin;

  /// No description provided for @designLanguage.
  ///
  /// In en, this message translates to:
  /// **'Design language'**
  String get designLanguage;

  /// No description provided for @presetsReshapeButtonsChipsInputsCards.
  ///
  /// In en, this message translates to:
  /// **'Presets reshape buttons, chips, inputs, cards, sheets, FABs and menus. Pick Custom to keep recipes and edit them in Controls.'**
  String get presetsReshapeButtonsChipsInputsCards;

  /// No description provided for @partColours.
  ///
  /// In en, this message translates to:
  /// **'Part colours'**
  String get partColours;

  /// No description provided for @byDefaultOneSettingsAccentColours.
  ///
  /// In en, this message translates to:
  /// **'By default one Settings accent colours every decorative UI part. Turn off Unified accent to give nav, feed, desk, and others their own accents. Status colours (success / warning / danger) stay semantic either way.'**
  String get byDefaultOneSettingsAccentColours;

  /// No description provided for @unifiedAccent.
  ///
  /// In en, this message translates to:
  /// **'Unified accent'**
  String get unifiedAccent;

  /// No description provided for @allColouredPartsShareTheSelected.
  ///
  /// In en, this message translates to:
  /// **'All coloured parts share the selected palette accent'**
  String get allColouredPartsShareTheSelected;

  /// No description provided for @perPartOverridesAreActive.
  ///
  /// In en, this message translates to:
  /// **'Per-part overrides are active'**
  String get perPartOverridesAreActive;

  /// No description provided for @uiComposition.
  ///
  /// In en, this message translates to:
  /// **'UI composition'**
  String get uiComposition;

  /// No description provided for @disableBuiltInShellChromeSlots.
  ///
  /// In en, this message translates to:
  /// **'Disable built-in shell / chrome slots or attach Elpian panels (replace, before, after, wrap). Live programs use `code` / `program` with `Decillion.api(ns, action, body)` against the core client. New sections go in `ui.islands` (home tabs, profile, pages). Wrap trees may embed the built-in via `ThemeHostChild`.'**
  String get disableBuiltInShellChromeSlots;

  /// No description provided for @disabledSlots.
  ///
  /// In en, this message translates to:
  /// **'Disabled slots'**
  String get disabledSlots;

  /// No description provided for @elpianPanelOnHomeYouExample.
  ///
  /// In en, this message translates to:
  /// **'Elpian panel on home.you (example)'**
  String get elpianPanelOnHomeYouExample;

  /// No description provided for @livePreview2.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get livePreview2;

  /// No description provided for @buttonRecipe.
  ///
  /// In en, this message translates to:
  /// **'Button recipe'**
  String get buttonRecipe;

  /// No description provided for @cardRecipe.
  ///
  /// In en, this message translates to:
  /// **'Card recipe'**
  String get cardRecipe;

  /// No description provided for @toggleRecipe.
  ///
  /// In en, this message translates to:
  /// **'Toggle recipe'**
  String get toggleRecipe;

  /// No description provided for @fabRecipe.
  ///
  /// In en, this message translates to:
  /// **'FAB recipe'**
  String get fabRecipe;

  /// No description provided for @inputRecipe.
  ///
  /// In en, this message translates to:
  /// **'Input recipe'**
  String get inputRecipe;

  /// No description provided for @chatBubbleRecipe.
  ///
  /// In en, this message translates to:
  /// **'Chat bubble recipe'**
  String get chatBubbleRecipe;

  /// No description provided for @tipUseTheJsonTabFor.
  ///
  /// In en, this message translates to:
  /// **'Tip: use the JSON tab for full richness — gradients, per-state hovered/pressed/selected styles, typography, iconography, extras slots, and global graphics (grain/sheen/vignette).'**
  String get tipUseTheJsonTabFor;

  /// No description provided for @decillionThemeV1Json.
  ///
  /// In en, this message translates to:
  /// **'decillion.theme/v1 JSON'**
  String get decillionThemeV1Json;

  /// No description provided for @applyJsonToDraft.
  ///
  /// In en, this message translates to:
  /// **'Apply JSON to draft'**
  String get applyJsonToDraft;

  /// No description provided for @primary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get primary;

  /// No description provided for @outline.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get outline;

  /// No description provided for @chip.
  ///
  /// In en, this message translates to:
  /// **'Chip'**
  String get chip;

  /// No description provided for @inputField.
  ///
  /// In en, this message translates to:
  /// **'Input field'**
  String get inputField;

  /// No description provided for @typedInThisLanguage.
  ///
  /// In en, this message translates to:
  /// **'Typed in this language'**
  String get typedInThisLanguage;

  /// No description provided for @cardPanelChromeFollowsTheLanguage.
  ///
  /// In en, this message translates to:
  /// **'Card / panel chrome follows the language fill, radius and border.'**
  String get cardPanelChromeFollowsTheLanguage;

  /// No description provided for @hexColour.
  ///
  /// In en, this message translates to:
  /// **'Hex colour'**
  String get hexColour;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @hex.
  ///
  /// In en, this message translates to:
  /// **'Hex'**
  String get hex;

  /// No description provided for @usingPaletteAccent.
  ///
  /// In en, this message translates to:
  /// **'Using palette accent'**
  String get usingPaletteAccent;

  /// No description provided for @radius.
  ///
  /// In en, this message translates to:
  /// **'Radius {value}'**
  String radius(Object value);

  /// No description provided for @border.
  ///
  /// In en, this message translates to:
  /// **'Border {value}'**
  String border(Object value);

  /// No description provided for @elevation.
  ///
  /// In en, this message translates to:
  /// **'Elevation {value}'**
  String elevation(Object value);

  /// No description provided for @ink.
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get ink;

  /// No description provided for @motionPressMs.
  ///
  /// In en, this message translates to:
  /// **'Motion · press {value} · {durationMs}ms'**
  String motionPressMs(Object value, Object durationMs);

  /// No description provided for @glow.
  ///
  /// In en, this message translates to:
  /// **'Glow {value}'**
  String glow(Object value);

  /// No description provided for @sheen.
  ///
  /// In en, this message translates to:
  /// **'Sheen {value}'**
  String sheen(Object value);

  /// No description provided for @opacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity {value}'**
  String opacity(Object value);

  /// No description provided for @addedTo.
  ///
  /// In en, this message translates to:
  /// **'{name} added to {title}'**
  String addedTo(Object name, Object title);

  /// No description provided for @couldNotAdd2.
  ///
  /// In en, this message translates to:
  /// **'Could not add {name}: {e}'**
  String couldNotAdd2(Object name, Object e);

  /// No description provided for @searchDecillionStore.
  ///
  /// In en, this message translates to:
  /// **'Search Decillion Store'**
  String get searchDecillionStore;

  /// No description provided for @discoverAgentsAndAppsOnDecillion.
  ///
  /// In en, this message translates to:
  /// **'Discover agents and apps on Decillion'**
  String get discoverAgentsAndAppsOnDecillion;

  /// No description provided for @nothingPublishedHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing published here yet'**
  String get nothingPublishedHereYet;

  /// No description provided for @appsAppearHereWhenCreatorsPublish.
  ///
  /// In en, this message translates to:
  /// **'Apps appear here when creators publish them.'**
  String get appsAppearHereWhenCreatorsPublish;

  /// No description provided for @browseAgentsThenAddOneTo.
  ///
  /// In en, this message translates to:
  /// **'Browse agents, then add one to a workspace or a direct chat.'**
  String get browseAgentsThenAddOneTo;

  /// No description provided for @nothingInThisCategory.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this category.'**
  String get nothingInThisCategory;

  /// No description provided for @topCharts.
  ///
  /// In en, this message translates to:
  /// **'Top charts'**
  String get topCharts;

  /// No description provided for @moreToExplore.
  ///
  /// In en, this message translates to:
  /// **'More to explore'**
  String get moreToExplore;

  /// No description provided for @all2.
  ///
  /// In en, this message translates to:
  /// **'All {shelfNoun}'**
  String all2(Object shelfNoun);

  /// No description provided for @couldnTLoadMoreTapTo.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'\'t load more. Tap to retry'**
  String get couldnTLoadMoreTapTo;

  /// No description provided for @addTo.
  ///
  /// In en, this message translates to:
  /// **'Add to'**
  String get addTo;

  /// No description provided for @addToASpace.
  ///
  /// In en, this message translates to:
  /// **'Add to a space'**
  String get addToASpace;

  /// No description provided for @chooseWhereShouldLiveAWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Choose where {listingName} should live — a workspace or a direct chat.'**
  String chooseWhereShouldLiveAWorkspace(Object listingName);

  /// No description provided for @createAWorkspaceOrOpenA.
  ///
  /// In en, this message translates to:
  /// **'Create a workspace or open a direct chat, then add from here.'**
  String get createAWorkspaceOrOpenA;

  /// No description provided for @directChats.
  ///
  /// In en, this message translates to:
  /// **'Direct chats'**
  String get directChats;

  /// No description provided for @publishToTheMarket.
  ///
  /// In en, this message translates to:
  /// **'Publish to the market'**
  String get publishToTheMarket;

  /// No description provided for @pickOneOfYourBotsAnd.
  ///
  /// In en, this message translates to:
  /// **'Pick one of your bots and set how it is listed.'**
  String get pickOneOfYourBotsAnd;

  /// No description provided for @youHaveNoBotsYetCreate.
  ///
  /// In en, this message translates to:
  /// **'You have no bots yet. Create an agent or app first.'**
  String get youHaveNoBotsYetCreate;

  /// No description provided for @bot.
  ///
  /// In en, this message translates to:
  /// **'Bot'**
  String get bot;

  /// No description provided for @youHaveNoAgentsYet.
  ///
  /// In en, this message translates to:
  /// **'You have no agents yet.'**
  String get youHaveNoAgentsYet;

  /// No description provided for @youHaveNoAppsYet.
  ///
  /// In en, this message translates to:
  /// **'You have no apps yet.'**
  String get youHaveNoAppsYet;

  /// No description provided for @leaveEmptyToUseTheBot.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the bot’s name.'**
  String get leaveEmptyToUseTheBot;

  /// No description provided for @freeToAddUsageIsStill2.
  ///
  /// In en, this message translates to:
  /// **'Free to add; usage is still billed.'**
  String get freeToAddUsageIsStill2;

  /// No description provided for @applied.
  ///
  /// In en, this message translates to:
  /// **'Applied “{name}”'**
  String applied(Object name);

  /// No description provided for @themeApplied.
  ///
  /// In en, this message translates to:
  /// **'Theme “{name}” applied'**
  String themeApplied(Object name);

  /// No description provided for @couldNotInstallTheme.
  ///
  /// In en, this message translates to:
  /// **'Could not install theme: {e}'**
  String couldNotInstallTheme(Object e);

  /// No description provided for @colorsGlassShapesAndShellLayout.
  ///
  /// In en, this message translates to:
  /// **'Colors, glass, shapes, and shell layout'**
  String get colorsGlassShapesAndShellLayout;

  /// No description provided for @includedWithDecillion.
  ///
  /// In en, this message translates to:
  /// **'Included with Decillion'**
  String get includedWithDecillion;

  /// No description provided for @swipeTheShelfApplyingOneRestyles.
  ///
  /// In en, this message translates to:
  /// **'Swipe the shelf. Applying one restyles the whole app.'**
  String get swipeTheShelfApplyingOneRestyles;

  /// No description provided for @fromTheStore.
  ///
  /// In en, this message translates to:
  /// **'From the store'**
  String get fromTheStore;

  /// No description provided for @couldNotLoadThemes.
  ///
  /// In en, this message translates to:
  /// **'Could not load themes'**
  String get couldNotLoadThemes;

  /// No description provided for @pullToRetry.
  ///
  /// In en, this message translates to:
  /// **'{error} — pull to retry'**
  String pullToRetry(Object error);

  /// No description provided for @noPublishedThemesYet.
  ///
  /// In en, this message translates to:
  /// **'No published themes yet'**
  String get noPublishedThemesYet;

  /// No description provided for @createOneInThemeStudioOr.
  ///
  /// In en, this message translates to:
  /// **'Create one in Theme Studio, or ask the Decillion assistant to design one.'**
  String get createOneInThemeStudioOr;

  /// No description provided for @restyleTheWholeApp.
  ///
  /// In en, this message translates to:
  /// **'Restyle the whole app'**
  String get restyleTheWholeApp;

  /// No description provided for @thePictureCouldNotBeStored.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be stored'**
  String get thePictureCouldNotBeStored;

  /// No description provided for @downloadFailed2.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {statusCode}'**
  String downloadFailed2(Object statusCode);

  /// No description provided for @messenger2.
  ///
  /// In en, this message translates to:
  /// **'messenger:{platform}:{chatId}'**
  String messenger2(Object platform, Object chatId);

  /// No description provided for @gatewayexception.
  ///
  /// In en, this message translates to:
  /// **'GatewayException({status}, {code}): {message}'**
  String gatewayexception(Object status, Object code, Object message);

  /// No description provided for @conversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get conversation;

  /// No description provided for @managedElpianVm.
  ///
  /// In en, this message translates to:
  /// **'Managed · Elpian VM'**
  String get managedElpianVm;

  /// No description provided for @managedQuickjs.
  ///
  /// In en, this message translates to:
  /// **'Managed · QuickJS'**
  String get managedQuickjs;

  /// No description provided for @managedDocker.
  ///
  /// In en, this message translates to:
  /// **'Managed · Docker'**
  String get managedDocker;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @readAndWrite2.
  ///
  /// In en, this message translates to:
  /// **'read and write'**
  String get readAndWrite2;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'read only'**
  String get readOnly;

  /// No description provided for @googleSignInIsNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In is not configured'**
  String get googleSignInIsNotConfigured;

  /// No description provided for @signInWithAppleIsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple is unavailable'**
  String get signInWithAppleIsUnavailable;

  /// No description provided for @signedInDevice.
  ///
  /// In en, this message translates to:
  /// **'Signed-in device'**
  String get signedInDevice;

  /// No description provided for @seen2.
  ///
  /// In en, this message translates to:
  /// **'Seen {year}-{value}-{value2}'**
  String seen2(Object year, Object value, Object value2);

  /// No description provided for @apiexception.
  ///
  /// In en, this message translates to:
  /// **'ApiException({status}, {code}): {message}'**
  String apiexception(Object status, Object code, Object message);

  /// No description provided for @theServerDidNotAnswerIn.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer in time'**
  String get theServerDidNotAnswerIn;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Network error: {message}'**
  String networkError(Object message);

  /// No description provided for @android.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get android;

  /// No description provided for @mac.
  ///
  /// In en, this message translates to:
  /// **'Mac'**
  String get mac;

  /// No description provided for @windows.
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get windows;

  /// No description provided for @linux.
  ///
  /// In en, this message translates to:
  /// **'Linux'**
  String get linux;

  /// No description provided for @webBrowser.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get webBrowser;

  /// No description provided for @signInFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in first.'**
  String get signInFirst;

  /// No description provided for @theServerGaveNoSession.
  ///
  /// In en, this message translates to:
  /// **'The server gave no session.'**
  String get theServerGaveNoSession;

  /// No description provided for @theServerDidNotAnswerIn2.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer in time.'**
  String get theServerDidNotAnswerIn2;

  /// No description provided for @theLoginWasStopped.
  ///
  /// In en, this message translates to:
  /// **'The login was stopped.'**
  String get theLoginWasStopped;

  /// No description provided for @thisTookTooLongStartAgain.
  ///
  /// In en, this message translates to:
  /// **'This took too long. Start again.'**
  String get thisTookTooLongStartAgain;

  /// No description provided for @thePluginCouldNotBeLoaded.
  ///
  /// In en, this message translates to:
  /// **'The plugin {id} could not be loaded.'**
  String thePluginCouldNotBeLoaded(Object id);

  /// No description provided for @theStreamWasRefused.
  ///
  /// In en, this message translates to:
  /// **'The stream was refused.'**
  String get theStreamWasRefused;

  /// No description provided for @navigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigation;

  /// No description provided for @topBar.
  ///
  /// In en, this message translates to:
  /// **'Top bar'**
  String get topBar;

  /// No description provided for @auth.
  ///
  /// In en, this message translates to:
  /// **'Auth'**
  String get auth;

  /// No description provided for @selection.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get selection;

  /// No description provided for @identityMarks.
  ///
  /// In en, this message translates to:
  /// **'Identity marks'**
  String get identityMarks;

  /// No description provided for @avatarHalos.
  ///
  /// In en, this message translates to:
  /// **'Avatar halos'**
  String get avatarHalos;

  /// No description provided for @chatBubbles.
  ///
  /// In en, this message translates to:
  /// **'Chat bubbles'**
  String get chatBubbles;

  /// No description provided for @themePackExceedsBytes.
  ///
  /// In en, this message translates to:
  /// **'theme pack exceeds {themePackMaxBytes} bytes'**
  String themePackExceedsBytes(Object themePackMaxBytes);

  /// No description provided for @materialExpressive.
  ///
  /// In en, this message translates to:
  /// **'Material Expressive'**
  String get materialExpressive;

  /// No description provided for @material3.
  ///
  /// In en, this message translates to:
  /// **'Material 3'**
  String get material3;

  /// No description provided for @fluent.
  ///
  /// In en, this message translates to:
  /// **'Fluent'**
  String get fluent;

  /// No description provided for @cupertino.
  ///
  /// In en, this message translates to:
  /// **'Cupertino'**
  String get cupertino;

  /// No description provided for @glass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get glass;

  /// No description provided for @flat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get flat;

  /// No description provided for @denseModern.
  ///
  /// In en, this message translates to:
  /// **'Dense modern'**
  String get denseModern;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistant;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @defaultBuddyGlassAndMaterial3.
  ///
  /// In en, this message translates to:
  /// **'Default Buddy glass and Material 3 Expressive look.'**
  String get defaultBuddyGlassAndMaterial3;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @violet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get violet;

  /// No description provided for @teal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get teal;

  /// No description provided for @rose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get rose;

  /// No description provided for @strongerBordersDenserInkReducedGlass.
  ///
  /// In en, this message translates to:
  /// **'Stronger borders, denser ink, reduced glass blur.'**
  String get strongerBordersDenserInkReducedGlass;

  /// No description provided for @forest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get forest;

  /// No description provided for @amber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get amber;

  /// No description provided for @tighterSpacingSmallerRadiiPhoneTabs.
  ///
  /// In en, this message translates to:
  /// **'Tighter spacing, smaller radii, phone tabs reordered.'**
  String get tighterSpacingSmallerRadiiPhoneTabs;

  /// No description provided for @indigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get indigo;

  /// No description provided for @slate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get slate;

  /// No description provided for @sharpIshCornersCompactControlsHighlight.
  ///
  /// In en, this message translates to:
  /// **'Sharp-ish corners, compact controls, highlight ink.'**
  String get sharpIshCornersCompactControlsHighlight;

  /// No description provided for @purple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get purple;

  /// No description provided for @green.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get green;

  /// No description provided for @orange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get orange;

  /// No description provided for @hardEdgesThickBordersOffsetShadows.
  ///
  /// In en, this message translates to:
  /// **'Hard edges, thick borders, offset shadows.'**
  String get hardEdgesThickBordersOffsetShadows;

  /// No description provided for @coral.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get coral;

  /// No description provided for @yellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get yellow;

  /// No description provided for @lime.
  ///
  /// In en, this message translates to:
  /// **'Lime'**
  String get lime;

  /// No description provided for @magenta.
  ///
  /// In en, this message translates to:
  /// **'Magenta'**
  String get magenta;

  /// No description provided for @iosLikeContinuousCornersAndHighlight.
  ///
  /// In en, this message translates to:
  /// **'iOS-like continuous corners and highlight presses.'**
  String get iosLikeContinuousCornersAndHighlight;

  /// No description provided for @pink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get pink;

  /// No description provided for @flatMaterial3ExpressiveWarmPaper.
  ///
  /// In en, this message translates to:
  /// **'Flat Material 3 Expressive. Warm paper, grey accent, hairline surfaces.'**
  String get flatMaterial3ExpressiveWarmPaper;

  /// No description provided for @grey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get grey;

  /// No description provided for @red.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get red;

  /// No description provided for @cyan.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get cyan;

  /// No description provided for @blueVariant.
  ///
  /// In en, this message translates to:
  /// **'Blue variant'**
  String get blueVariant;

  /// No description provided for @baseline.
  ///
  /// In en, this message translates to:
  /// **'Baseline'**
  String get baseline;

  /// No description provided for @greyVariant.
  ///
  /// In en, this message translates to:
  /// **'Grey variant'**
  String get greyVariant;

  /// No description provided for @taupe.
  ///
  /// In en, this message translates to:
  /// **'Taupe'**
  String get taupe;

  /// No description provided for @lagoon.
  ///
  /// In en, this message translates to:
  /// **'Lagoon'**
  String get lagoon;

  /// No description provided for @sage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get sage;

  /// No description provided for @clay.
  ///
  /// In en, this message translates to:
  /// **'Clay'**
  String get clay;

  /// No description provided for @copper.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get copper;

  /// No description provided for @plum.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get plum;

  /// No description provided for @lapis.
  ///
  /// In en, this message translates to:
  /// **'Lapis'**
  String get lapis;

  /// No description provided for @firoozeh.
  ///
  /// In en, this message translates to:
  /// **'Firoozeh'**
  String get firoozeh;

  /// No description provided for @saffron.
  ///
  /// In en, this message translates to:
  /// **'Saffron'**
  String get saffron;

  /// No description provided for @anar.
  ///
  /// In en, this message translates to:
  /// **'Anar'**
  String get anar;

  /// No description provided for @kaghaz.
  ///
  /// In en, this message translates to:
  /// **'Kaghaz'**
  String get kaghaz;

  /// No description provided for @isfahanTileworkColoursLapisFiroozehSaffron.
  ///
  /// In en, this message translates to:
  /// **'Isfahan tilework colours: lapis, firoozeh, saffron and anar on limestone paper, with a night-blue dark mode.'**
  String get isfahanTileworkColoursLapisFiroozehSaffron;

  /// No description provided for @resize.
  ///
  /// In en, this message translates to:
  /// **'Resize {label}'**
  String resize(Object label);

  /// No description provided for @hideLabel2.
  ///
  /// In en, this message translates to:
  /// **'Hide {label}'**
  String hideLabel2(Object label);

  /// No description provided for @swapSides.
  ///
  /// In en, this message translates to:
  /// **'Swap sides'**
  String get swapSides;

  /// No description provided for @showLabel2.
  ///
  /// In en, this message translates to:
  /// **'Show {label}'**
  String showLabel2(Object label);

  /// No description provided for @aCredential.
  ///
  /// In en, this message translates to:
  /// **'a credential'**
  String get aCredential;

  /// No description provided for @signInToApp.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {app}'**
  String signInToApp(Object app);

  /// No description provided for @anApp.
  ///
  /// In en, this message translates to:
  /// **'an app'**
  String get anApp;

  /// No description provided for @confirmThatEmailIsYours.
  ///
  /// In en, this message translates to:
  /// **'Confirm that {email} is yours'**
  String confirmThatEmailIsYours(Object email);

  /// No description provided for @yourEmail.
  ///
  /// In en, this message translates to:
  /// **'your email'**
  String get yourEmail;

  /// No description provided for @invitedByWhoOnDate.
  ///
  /// In en, this message translates to:
  /// **'Invited by @{who} · {date}'**
  String invitedByWhoOnDate(Object who, Object date);

  /// No description provided for @aTeammate.
  ///
  /// In en, this message translates to:
  /// **'a teammate'**
  String get aTeammate;

  /// No description provided for @youWillBeTakenToBaleChat.
  ///
  /// In en, this message translates to:
  /// **'You will be taken to the {bot} chat in Bale to pay. Prices are set by the server.'**
  String youWillBeTakenToBaleChat(Object bot);

  /// No description provided for @baleBotName.
  ///
  /// In en, this message translates to:
  /// **'Bale bot'**
  String get baleBotName;

  /// No description provided for @oneTimeCodeSendOnlyTo.
  ///
  /// In en, this message translates to:
  /// **'One-time code. {valid}Only send it to {bot}.'**
  String oneTimeCodeSendOnlyTo(Object valid, Object bot);

  /// No description provided for @validUntilClock.
  ///
  /// In en, this message translates to:
  /// **'Valid until {time}. '**
  String validUntilClock(Object time);

  /// No description provided for @theBot.
  ///
  /// In en, this message translates to:
  /// **'the bot'**
  String get theBot;

  /// No description provided for @skippedList.
  ///
  /// In en, this message translates to:
  /// **'Skipped: {list}.'**
  String skippedList(Object list);

  /// No description provided for @partnerKeyUsage.
  ///
  /// In en, this message translates to:
  /// **'{prefix}…{last4} · {calls} calls · last used {date}'**
  String partnerKeyUsage(
    Object prefix,
    Object last4,
    Object calls,
    Object date,
  );

  /// No description provided for @vcpuAndMemory.
  ///
  /// In en, this message translates to:
  /// **'{cpu} vCPU · {memory}'**
  String vcpuAndMemory(Object cpu, Object memory);

  /// No description provided for @deleteNameQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteNameQuestion(Object name);

  /// No description provided for @thisUser.
  ///
  /// In en, this message translates to:
  /// **'this user'**
  String get thisUser;

  /// No description provided for @thisProject.
  ///
  /// In en, this message translates to:
  /// **'this project'**
  String get thisProject;

  /// No description provided for @thisAgent.
  ///
  /// In en, this message translates to:
  /// **'this agent'**
  String get thisAgent;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editName(Object name);

  /// No description provided for @signsInWithItFromNowOn.
  ///
  /// In en, this message translates to:
  /// **'{name} signs in with it from now on. Share it with them over a private channel.'**
  String signsInWithItFromNowOn(Object name);

  /// No description provided for @theUser.
  ///
  /// In en, this message translates to:
  /// **'The user'**
  String get theUser;

  /// No description provided for @addedToWalletRightAway.
  ///
  /// In en, this message translates to:
  /// **'Added to {wallet} right away. 100 credits = \$1.'**
  String addedToWalletRightAway(Object wallet);

  /// No description provided for @thisWallet.
  ///
  /// In en, this message translates to:
  /// **'this wallet'**
  String get thisWallet;

  /// No description provided for @namesWallet.
  ///
  /// In en, this message translates to:
  /// **'{name}’s wallet'**
  String namesWallet(Object name);

  /// No description provided for @denyNameQuestion.
  ///
  /// In en, this message translates to:
  /// **'Deny {name}?'**
  String denyNameQuestion(Object name);

  /// No description provided for @thisListing.
  ///
  /// In en, this message translates to:
  /// **'this listing'**
  String get thisListing;

  /// No description provided for @updatedAtLive.
  ///
  /// In en, this message translates to:
  /// **'Updated {time} · live every 3s'**
  String updatedAtLive(Object time);

  /// No description provided for @updatedAtPaused.
  ///
  /// In en, this message translates to:
  /// **'Updated {time} · paused'**
  String updatedAtPaused(Object time);

  /// No description provided for @adminsAlreadyInStayMembers.
  ///
  /// In en, this message translates to:
  /// **'Admins already in {project} stay members; new admins are no longer added.'**
  String adminsAlreadyInStayMembers(Object project);

  /// No description provided for @theProject.
  ///
  /// In en, this message translates to:
  /// **'the project'**
  String get theProject;

  /// No description provided for @reasonOnAPost.
  ///
  /// In en, this message translates to:
  /// **'{reason} · a post'**
  String reasonOnAPost(Object reason);

  /// No description provided for @reasonOnAPostRemoved.
  ///
  /// In en, this message translates to:
  /// **'{reason} · a post (removed)'**
  String reasonOnAPostRemoved(Object reason);

  /// No description provided for @lastLookResult.
  ///
  /// In en, this message translates to:
  /// **'Last look: {result}\n'**
  String lastLookResult(Object result);

  /// No description provided for @whatYourAssistantDoesAway.
  ///
  /// In en, this message translates to:
  /// **'What your assistant does while you are away. It only reads: anything else waits for you.'**
  String get whatYourAssistantDoesAway;

  /// No description provided for @connectSourceName.
  ///
  /// In en, this message translates to:
  /// **'Connect {source}'**
  String connectSourceName(Object source);

  /// No description provided for @theSource.
  ///
  /// In en, this message translates to:
  /// **'the source'**
  String get theSource;

  /// No description provided for @projectWorkspacePath.
  ///
  /// In en, this message translates to:
  /// **'{project} · /workspace/{path}'**
  String projectWorkspacePath(Object project, Object path);

  /// No description provided for @aProject.
  ///
  /// In en, this message translates to:
  /// **'A project'**
  String get aProject;

  /// No description provided for @aboutTheMessageYouChose.
  ///
  /// In en, this message translates to:
  /// **'About the message you chose'**
  String get aboutTheMessageYouChose;

  /// No description provided for @aboutCountMessages.
  ///
  /// In en, this message translates to:
  /// **'About {count} messages'**
  String aboutCountMessages(Object count);

  /// No description provided for @youAskedAgent.
  ///
  /// In en, this message translates to:
  /// **'You asked {agent}'**
  String youAskedAgent(Object agent);

  /// No description provided for @openNamed.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String openNamed(Object name);

  /// No description provided for @pinnedApp.
  ///
  /// In en, this message translates to:
  /// **'pinned app'**
  String get pinnedApp;

  /// No description provided for @modelsOpenAiCompatibleCalls.
  ///
  /// In en, this message translates to:
  /// **'Models: OpenAI-compatible Bearer calls to /v1/chat/completions, /v1/embeddings, /v1/images/generations, /v1/models and more{host}.'**
  String modelsOpenAiCompatibleCalls(Object host);

  /// No description provided for @onYourNodesDeveloperHost.
  ///
  /// In en, this message translates to:
  /// **' on your node\'\'s developer host'**
  String get onYourNodesDeveloperHost;

  /// No description provided for @logStatusLine.
  ///
  /// In en, this message translates to:
  /// **'Status {status} · {latency} ms · {cost}'**
  String logStatusLine(Object status, Object latency, Object cost);

  /// No description provided for @logModelLine.
  ///
  /// In en, this message translates to:
  /// **'Model {model}{asked}'**
  String logModelLine(Object model, Object asked);

  /// No description provided for @logAskedFor.
  ///
  /// In en, this message translates to:
  /// **' (asked for {model})'**
  String logAskedFor(Object model);

  /// No description provided for @logKeyLine.
  ///
  /// In en, this message translates to:
  /// **'Key {key} · {date}'**
  String logKeyLine(Object key, Object date);

  /// No description provided for @logErrorLine.
  ///
  /// In en, this message translates to:
  /// **'Error {error}'**
  String logErrorLine(Object error);

  /// No description provided for @logRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get logRequestTitle;

  /// No description provided for @logResponseTitle.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get logResponseTitle;

  /// No description provided for @versionNumber.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionNumber(Object version);

  /// No description provided for @versionNumberWithGodot.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · with Godot'**
  String versionNumberWithGodot(Object version);

  /// No description provided for @binaryFileSize.
  ///
  /// In en, this message translates to:
  /// **'Binary file · {size}'**
  String binaryFileSize(Object size);

  /// No description provided for @binaryFileSizeTruncated.
  ///
  /// In en, this message translates to:
  /// **'Binary file · {size} · first {limit} shown'**
  String binaryFileSizeTruncated(Object size, Object limit);

  /// No description provided for @tokensInOut.
  ///
  /// In en, this message translates to:
  /// **'{tokensIn} in / {tokensOut} out tokens'**
  String tokensInOut(Object tokensIn, Object tokensOut);

  /// No description provided for @tokensInOutCost.
  ///
  /// In en, this message translates to:
  /// **'{tokensIn} in / {tokensOut} out tokens · {cost}'**
  String tokensInOutCost(Object tokensIn, Object tokensOut, Object cost);

  /// No description provided for @syncingNamesNoCount.
  ///
  /// In en, this message translates to:
  /// **'Syncing {names}'**
  String syncingNamesNoCount(Object names);

  /// No description provided for @syncingNamesOneChat.
  ///
  /// In en, this message translates to:
  /// **'Syncing {names} · 1 chat'**
  String syncingNamesOneChat(Object names);

  /// No description provided for @syncingNamesChats.
  ///
  /// In en, this message translates to:
  /// **'Syncing {names} · {count} chats'**
  String syncingNamesChats(Object names, Object count);

  /// No description provided for @forwardedPostFrom.
  ///
  /// In en, this message translates to:
  /// **'Forwarded post from {who}'**
  String forwardedPostFrom(Object who);

  /// No description provided for @stagePercentContinue.
  ///
  /// In en, this message translates to:
  /// **'↓ {value} continue'**
  String stagePercentContinue(Object value);

  /// No description provided for @anAgentNeedsThing.
  ///
  /// In en, this message translates to:
  /// **'An agent needs {thing}'**
  String anAgentNeedsThing(Object thing);

  /// No description provided for @thisAppLower.
  ///
  /// In en, this message translates to:
  /// **'this app'**
  String get thisAppLower;

  /// No description provided for @everyOneIsBilledByProvider.
  ///
  /// In en, this message translates to:
  /// **'Every one is billed by {provider}.'**
  String everyOneIsBilledByProvider(Object provider);

  /// No description provided for @youAskedPlain.
  ///
  /// In en, this message translates to:
  /// **'You asked'**
  String get youAskedPlain;

  /// No description provided for @forwardedPostPlain.
  ///
  /// In en, this message translates to:
  /// **'Forwarded post'**
  String get forwardedPostPlain;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @mAgo.
  ///
  /// In en, this message translates to:
  /// **'{inMinutes}m ago'**
  String mAgo(Object inMinutes);

  /// No description provided for @hAgo.
  ///
  /// In en, this message translates to:
  /// **'{inHours}h ago'**
  String hAgo(Object inHours);

  /// No description provided for @dAgo2.
  ///
  /// In en, this message translates to:
  /// **'{inDays}d ago'**
  String dAgo2(Object inDays);

  /// No description provided for @theFileIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'the file is empty'**
  String get theFileIsEmpty;

  /// No description provided for @addAtLeastOneModel.
  ///
  /// In en, this message translates to:
  /// **'Add at least one model.'**
  String get addAtLeastOneModel;

  /// No description provided for @apiKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'API key required.'**
  String get apiKeyRequired;

  /// No description provided for @neverInventFactsFiguresOrDates.
  ///
  /// In en, this message translates to:
  /// **'Never invent facts, figures or dates; say when you are not sure.'**
  String get neverInventFactsFiguresOrDates;

  /// No description provided for @took.
  ///
  /// In en, this message translates to:
  /// **' · took {ms}'**
  String took(Object ms);

  /// No description provided for @deletedAccount.
  ///
  /// In en, this message translates to:
  /// **'Deleted account'**
  String get deletedAccount;

  /// No description provided for @needsAPrice2.
  ///
  /// In en, this message translates to:
  /// **'needs a price'**
  String get needsAPrice2;

  /// No description provided for @finishSigningInInYourBrowser.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in your browser; the web app opens signed in.'**
  String get finishSigningInInYourBrowser;

  /// No description provided for @floatsOverHome.
  ///
  /// In en, this message translates to:
  /// **'Floats over home'**
  String get floatsOverHome;

  /// No description provided for @aDeletedPlatform.
  ///
  /// In en, this message translates to:
  /// **'a deleted platform'**
  String get aDeletedPlatform;

  /// No description provided for @useReasonablePlaceholdersForNowAnd.
  ///
  /// In en, this message translates to:
  /// **'Use reasonable placeholders for now and carry on; I will fill them in later.'**
  String get useReasonablePlaceholdersForNowAnd;

  /// No description provided for @minAgo.
  ///
  /// In en, this message translates to:
  /// **'{inMinutes} min ago'**
  String minAgo(Object inMinutes);

  /// No description provided for @hAgo2.
  ///
  /// In en, this message translates to:
  /// **'{inHours} h ago'**
  String hAgo2(Object inHours);

  /// No description provided for @hMin2.
  ///
  /// In en, this message translates to:
  /// **'{inHours} h {value} min'**
  String hMin2(Object inHours, Object value);

  /// No description provided for @dispatching.
  ///
  /// In en, this message translates to:
  /// **'Dispatching'**
  String get dispatching;

  /// No description provided for @plan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plan;

  /// No description provided for @sandboxOutput.
  ///
  /// In en, this message translates to:
  /// **'Sandbox output'**
  String get sandboxOutput;

  /// No description provided for @calling.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get calling;

  /// No description provided for @theLatestMessages.
  ///
  /// In en, this message translates to:
  /// **'the latest {n} messages'**
  String theLatestMessages(Object n);

  /// No description provided for @yourAnswer2.
  ///
  /// In en, this message translates to:
  /// **'your answer'**
  String get yourAnswer2;

  /// No description provided for @notInTheExpectedFormat.
  ///
  /// In en, this message translates to:
  /// **'Not in the expected format'**
  String get notInTheExpectedFormat;

  /// No description provided for @notRespondingRightNow.
  ///
  /// In en, this message translates to:
  /// **'Not responding right now.'**
  String get notRespondingRightNow;

  /// No description provided for @doesNotTakeFilesInThis.
  ///
  /// In en, this message translates to:
  /// **'{platformName} does not take files in this chat.'**
  String doesNotTakeFilesInThis(Object platformName);

  /// No description provided for @thatFileIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'That file is empty.'**
  String get thatFileIsEmpty;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @deletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleted message'**
  String get deletedMessage;

  /// No description provided for @photo2.
  ///
  /// In en, this message translates to:
  /// **'📷 Photo'**
  String get photo2;

  /// No description provided for @video3.
  ///
  /// In en, this message translates to:
  /// **'🎬 Video'**
  String get video3;

  /// No description provided for @voiceMessage.
  ///
  /// In en, this message translates to:
  /// **'🎤 Voice message'**
  String get voiceMessage;

  /// No description provided for @sticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get sticker;

  /// No description provided for @location2.
  ///
  /// In en, this message translates to:
  /// **'📍 Location'**
  String get location2;

  /// No description provided for @theyAreAlreadyInOrCannot.
  ///
  /// In en, this message translates to:
  /// **'They are already in, or cannot be added from here.'**
  String get theyAreAlreadyInOrCannot;

  /// No description provided for @giveTheGroupAName.
  ///
  /// In en, this message translates to:
  /// **'Give the group a name.'**
  String get giveTheGroupAName;

  /// No description provided for @theNameNeedsAtLeastCharacters.
  ///
  /// In en, this message translates to:
  /// **'The name needs at least {minLength} characters.'**
  String theNameNeedsAtLeastCharacters(Object minLength);

  /// No description provided for @theNameCanHaveCharactersAt.
  ///
  /// In en, this message translates to:
  /// **'The name can have {maxLength} characters at most.'**
  String theNameCanHaveCharactersAt(Object maxLength);

  /// No description provided for @addAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Add at least {minLength} {value}.'**
  String addAtLeast(Object minLength, Object value);

  /// No description provided for @addAtLeastOnePerson.
  ///
  /// In en, this message translates to:
  /// **'Add at least one person.'**
  String get addAtLeastOnePerson;

  /// No description provided for @aGroupHereCanHavePeople.
  ///
  /// In en, this message translates to:
  /// **'A group here can have {maxLength} people besides you at most.'**
  String aGroupHereCanHavePeople(Object maxLength);

  /// No description provided for @thisKindOfGroupNeedsA.
  ///
  /// In en, this message translates to:
  /// **'This kind of group needs a topic.'**
  String get thisKindOfGroupNeedsA;

  /// No description provided for @theTopicCanHaveCharactersAt.
  ///
  /// In en, this message translates to:
  /// **'The topic can have {maxLength} characters at most.'**
  String theTopicCanHaveCharactersAt(Object maxLength);

  /// No description provided for @thisKindOfGroupNeedsA2.
  ///
  /// In en, this message translates to:
  /// **'This kind of group needs a username.'**
  String get thisKindOfGroupNeedsA2;

  /// No description provided for @thisKindOfGroupNeedsA3.
  ///
  /// In en, this message translates to:
  /// **'This kind of group needs a picture.'**
  String get thisKindOfGroupNeedsA3;

  /// No description provided for @theTitleNeeds5To120.
  ///
  /// In en, this message translates to:
  /// **'The title needs 5 to 120 characters.'**
  String get theTitleNeeds5To120;

  /// No description provided for @addAtMost10Skills.
  ///
  /// In en, this message translates to:
  /// **'Add at most 10 skills.'**
  String get addAtMost10Skills;

  /// No description provided for @hallRoom.
  ///
  /// In en, this message translates to:
  /// **'Hall room'**
  String get hallRoom;

  /// No description provided for @addFailed.
  ///
  /// In en, this message translates to:
  /// **'Add failed: {e}'**
  String addFailed(Object e);

  /// No description provided for @sAgo.
  ///
  /// In en, this message translates to:
  /// **'{inSeconds}s ago'**
  String sAgo(Object inSeconds);

  /// No description provided for @inS.
  ///
  /// In en, this message translates to:
  /// **'in {value}s'**
  String inS(Object value);

  /// No description provided for @inM.
  ///
  /// In en, this message translates to:
  /// **'in {inMinutes}m'**
  String inM(Object inMinutes);

  /// No description provided for @inH.
  ///
  /// In en, this message translates to:
  /// **'in {inHours}h'**
  String inH(Object inHours);

  /// No description provided for @theDesktopDidNotSayWhere.
  ///
  /// In en, this message translates to:
  /// **'The desktop did not say where it is.'**
  String get theDesktopDidNotSayWhere;

  /// No description provided for @buddyIsFreeToStartBuy.
  ///
  /// In en, this message translates to:
  /// **'Buddy is free to start. Buy credits for agent work, models and compute. Granted and purchased credits appear in your wallet; projects spend from the balance of whoever pays for the work.'**
  String get buddyIsFreeToStartBuy;

  /// No description provided for @enterTheDockerImage.
  ///
  /// In en, this message translates to:
  /// **'Enter the docker image.'**
  String get enterTheDockerImage;

  /// No description provided for @enterAPort165535.
  ///
  /// In en, this message translates to:
  /// **'Enter a port (1–65535).'**
  String get enterAPort165535;

  /// No description provided for @theMcpPathStartsWith.
  ///
  /// In en, this message translates to:
  /// **'The MCP path starts with /.'**
  String get theMcpPathStartsWith;

  /// No description provided for @theAppSentNothingToShow.
  ///
  /// In en, this message translates to:
  /// **'the app sent nothing to show'**
  String get theAppSentNothingToShow;

  /// No description provided for @thatAppDidNotOfferA.
  ///
  /// In en, this message translates to:
  /// **'That app did not offer a sign-in page.'**
  String get thatAppDidNotOfferA;

  /// No description provided for @theProviderDidNotReturnAn.
  ///
  /// In en, this message translates to:
  /// **'The provider did not return an authorization code.'**
  String get theProviderDidNotReturnAn;

  /// No description provided for @signInCameBackForA.
  ///
  /// In en, this message translates to:
  /// **'Sign-in came back for a different attempt.'**
  String get signInCameBackForA;

  /// No description provided for @couldNotCompleteSignInWith.
  ///
  /// In en, this message translates to:
  /// **'Could not complete sign-in with that app.'**
  String get couldNotCompleteSignInWith;

  /// No description provided for @aiAgent.
  ///
  /// In en, this message translates to:
  /// **'AI agent'**
  String get aiAgent;

  /// No description provided for @notesVoice.
  ///
  /// In en, this message translates to:
  /// **'Notes & voice'**
  String get notesVoice;

  /// No description provided for @main.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get main;

  /// No description provided for @invalidGatewayPreviewPath.
  ///
  /// In en, this message translates to:
  /// **'Invalid gateway preview path'**
  String get invalidGatewayPreviewPath;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @useTheGoogleProvidedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Use the Google-provided sign-in button on this platform'**
  String get useTheGoogleProvidedSignIn;

  /// No description provided for @appleDidNotReturnAnIdentity.
  ///
  /// In en, this message translates to:
  /// **'Apple did not return an identity token'**
  String get appleDidNotReturnAnIdentity;

  /// No description provided for @n1Credit.
  ///
  /// In en, this message translates to:
  /// **'{sign}<1 credit'**
  String n1Credit(Object sign);

  /// No description provided for @activeNow.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get activeNow;

  /// No description provided for @activeMinAgo.
  ///
  /// In en, this message translates to:
  /// **'Active {value} min ago'**
  String activeMinAgo(Object value);

  /// No description provided for @activeHAgo.
  ///
  /// In en, this message translates to:
  /// **'Active {value} h ago'**
  String activeHAgo(Object value);

  /// No description provided for @activeDAgo.
  ///
  /// In en, this message translates to:
  /// **'Active {value} d ago'**
  String activeDAgo(Object value);

  /// No description provided for @metaIdRequired.
  ///
  /// In en, this message translates to:
  /// **'meta.id required'**
  String get metaIdRequired;

  /// No description provided for @metaNameRequired.
  ///
  /// In en, this message translates to:
  /// **'meta.name required'**
  String get metaNameRequired;

  /// No description provided for @sky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get sky;

  /// No description provided for @highContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get highContrast;

  /// No description provided for @compact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get compact;

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get paper;

  /// No description provided for @kashi.
  ///
  /// In en, this message translates to:
  /// **'Kashi'**
  String get kashi;

  /// No description provided for @vazirmatn.
  ///
  /// In en, this message translates to:
  /// **'Vazirmatn'**
  String get vazirmatn;

  /// No description provided for @packColour.
  ///
  /// In en, this message translates to:
  /// **'{pack} colour'**
  String packColour(Object pack);

  /// No description provided for @adminApi.
  ///
  /// In en, this message translates to:
  /// **'Admin API'**
  String get adminApi;

  /// No description provided for @deleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get deleteForEveryone;

  /// No description provided for @edited2.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get edited2;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @from2.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from2;

  /// No description provided for @hall.
  ///
  /// In en, this message translates to:
  /// **'Hall'**
  String get hall;

  /// No description provided for @hideForMe.
  ///
  /// In en, this message translates to:
  /// **'Hide for me'**
  String get hideForMe;

  /// No description provided for @keepFiles.
  ///
  /// In en, this message translates to:
  /// **'Keep files'**
  String get keepFiles;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @photoOrVideo.
  ///
  /// In en, this message translates to:
  /// **'Photo or video'**
  String get photoOrVideo;

  /// No description provided for @poll.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get poll;

  /// No description provided for @react2.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get react2;

  /// No description provided for @savedToTheVault.
  ///
  /// In en, this message translates to:
  /// **'Saved to the vault'**
  String get savedToTheVault;

  /// No description provided for @showOnScreen.
  ///
  /// In en, this message translates to:
  /// **'Show on screen'**
  String get showOnScreen;

  /// No description provided for @thisActionCanRemoveOrDisable.
  ///
  /// In en, this message translates to:
  /// **'This action can remove or disable data.'**
  String get thisActionCanRemoveOrDisable;

  /// No description provided for @coding.
  ///
  /// In en, this message translates to:
  /// **'Coding'**
  String get coding;

  /// No description provided for @coordination.
  ///
  /// In en, this message translates to:
  /// **'Coordination'**
  String get coordination;

  /// No description provided for @elpianReport.
  ///
  /// In en, this message translates to:
  /// **'Elpian report'**
  String get elpianReport;

  /// No description provided for @enterOrGenerateAPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter or generate a password'**
  String get enterOrGenerateAPassword;

  /// No description provided for @fair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get fair;

  /// No description provided for @good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// No description provided for @hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// No description provided for @interrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get interrupted;

  /// No description provided for @invites.
  ///
  /// In en, this message translates to:
  /// **'Invites'**
  String get invites;

  /// No description provided for @liveRoom.
  ///
  /// In en, this message translates to:
  /// **'Live room'**
  String get liveRoom;

  /// No description provided for @monitoring.
  ///
  /// In en, this message translates to:
  /// **'Monitoring'**
  String get monitoring;

  /// No description provided for @strong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get strong;

  /// No description provided for @tooShort.
  ///
  /// In en, this message translates to:
  /// **'Too short'**
  String get tooShort;

  /// No description provided for @videoConnected.
  ///
  /// In en, this message translates to:
  /// **'Video connected'**
  String get videoConnected;

  /// No description provided for @videoConnecting.
  ///
  /// In en, this message translates to:
  /// **'Video connecting…'**
  String get videoConnecting;

  /// No description provided for @voiceConnected.
  ///
  /// In en, this message translates to:
  /// **'Voice connected'**
  String get voiceConnected;

  /// No description provided for @voiceConnecting.
  ///
  /// In en, this message translates to:
  /// **'Voice connecting…'**
  String get voiceConnecting;

  /// No description provided for @webReport.
  ///
  /// In en, this message translates to:
  /// **'Web report'**
  String get webReport;

  /// No description provided for @writing.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get writing;

  /// No description provided for @idle.
  ///
  /// In en, this message translates to:
  /// **'idle'**
  String get idle;

  /// No description provided for @itIsTakingTooLongTo.
  ///
  /// In en, this message translates to:
  /// **'it is taking too long to wake up'**
  String get itIsTakingTooLongTo;

  /// No description provided for @live3.
  ///
  /// In en, this message translates to:
  /// **'live'**
  String get live3;

  /// No description provided for @couldNotRenameThread.
  ///
  /// In en, this message translates to:
  /// **'Could not rename: {e}'**
  String couldNotRenameThread(Object e);

  /// No description provided for @couldNotDeleteThread.
  ///
  /// In en, this message translates to:
  /// **'Could not delete: {e}'**
  String couldNotDeleteThread(Object e);

  /// No description provided for @countFound.
  ///
  /// In en, this message translates to:
  /// **'{count} found'**
  String countFound(Object count);

  /// No description provided for @n00000600.
  ///
  /// In en, this message translates to:
  /// **'00:00 – 06:00'**
  String get n00000600;

  /// No description provided for @n100.
  ///
  /// In en, this message translates to:
  /// **'100'**
  String get n100;

  /// No description provided for @n200.
  ///
  /// In en, this message translates to:
  /// **'200'**
  String get n200;

  /// No description provided for @n22000800.
  ///
  /// In en, this message translates to:
  /// **'22:00 – 08:00'**
  String get n22000800;

  /// No description provided for @n23000700.
  ///
  /// In en, this message translates to:
  /// **'23:00 – 07:00'**
  String get n23000700;

  /// No description provided for @n25.
  ///
  /// In en, this message translates to:
  /// **'25'**
  String get n25;

  /// No description provided for @n50.
  ///
  /// In en, this message translates to:
  /// **'50'**
  String get n50;

  /// No description provided for @calls.
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get calls;

  /// No description provided for @directMessages.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get directMessages;

  /// No description provided for @ethereum.
  ///
  /// In en, this message translates to:
  /// **'Ethereum'**
  String get ethereum;

  /// No description provided for @incomingCallAlerts.
  ///
  /// In en, this message translates to:
  /// **'Incoming call alerts'**
  String get incomingCallAlerts;

  /// No description provided for @javascript.
  ///
  /// In en, this message translates to:
  /// **'JavaScript'**
  String get javascript;

  /// No description provided for @member2.
  ///
  /// In en, this message translates to:
  /// **'MEMBER'**
  String get member2;

  /// No description provided for @messagesInProjectRooms.
  ///
  /// In en, this message translates to:
  /// **'Messages in project rooms'**
  String get messagesInProjectRooms;

  /// No description provided for @paypal.
  ///
  /// In en, this message translates to:
  /// **'PayPal'**
  String get paypal;

  /// No description provided for @projectInvitations.
  ///
  /// In en, this message translates to:
  /// **'Project invitations'**
  String get projectInvitations;

  /// No description provided for @quickjs.
  ///
  /// In en, this message translates to:
  /// **'QuickJS'**
  String get quickjs;

  /// No description provided for @whoMayInviteYou.
  ///
  /// In en, this message translates to:
  /// **'Who may invite you'**
  String get whoMayInviteYou;

  /// No description provided for @whoMayMessageYou.
  ///
  /// In en, this message translates to:
  /// **'Who may message you'**
  String get whoMayMessageYou;

  /// No description provided for @whoMayVideoCallYou.
  ///
  /// In en, this message translates to:
  /// **'Who may video-call you'**
  String get whoMayVideoCallYou;

  /// No description provided for @whoMayVoiceCallYou.
  ///
  /// In en, this message translates to:
  /// **'Who may voice-call you'**
  String get whoMayVoiceCallYou;

  /// No description provided for @credits2.
  ///
  /// In en, this message translates to:
  /// **'credits'**
  String get credits2;

  /// No description provided for @unreadAcrossYourChats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread across your chats} other{{count} unread across your chats}}'**
  String unreadAcrossYourChats(num count);

  /// No description provided for @roomsTag.
  ///
  /// In en, this message translates to:
  /// **'{count} ROOMS'**
  String roomsTag(Object count);

  /// No description provided for @newCountChip.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String newCountChip(Object count);

  /// No description provided for @pendingCountChip.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String pendingCountChip(Object count);

  /// No description provided for @pinned2.
  ///
  /// In en, this message translates to:
  /// **'PINNED'**
  String get pinned2;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'RECENT'**
  String get recent;

  /// No description provided for @room3.
  ///
  /// In en, this message translates to:
  /// **'ROOM'**
  String get room3;

  /// No description provided for @agent3.
  ///
  /// In en, this message translates to:
  /// **'AGENT'**
  String get agent3;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'credit'**
  String get credit;

  /// No description provided for @newRepliesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new reply} other{{count} new replies}}'**
  String newRepliesCount(num count);

  /// No description provided for @postsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post} other{{count} posts}}'**
  String postsCountLabel(num count);

  /// No description provided for @youColonText.
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String youColonText(Object text);

  /// No description provided for @working3.
  ///
  /// In en, this message translates to:
  /// **'working'**
  String get working3;

  /// No description provided for @writing2.
  ///
  /// In en, this message translates to:
  /// **'writing'**
  String get writing2;

  /// No description provided for @thingsNeedYou.
  ///
  /// In en, this message translates to:
  /// **'things need you'**
  String get thingsNeedYou;

  /// No description provided for @thingNeedsYou.
  ///
  /// In en, this message translates to:
  /// **'thing needs you'**
  String get thingNeedsYou;

  /// No description provided for @health2.
  ///
  /// In en, this message translates to:
  /// **'health'**
  String get health2;

  /// No description provided for @deployCheckNeedsFixing.
  ///
  /// In en, this message translates to:
  /// **'deploy check needs fixing'**
  String get deployCheckNeedsFixing;

  /// No description provided for @deployChecksNeedFixing.
  ///
  /// In en, this message translates to:
  /// **'deploy checks need fixing'**
  String get deployChecksNeedFixing;

  /// No description provided for @payoutRequest.
  ///
  /// In en, this message translates to:
  /// **'payout request'**
  String get payoutRequest;

  /// No description provided for @payoutRequests.
  ///
  /// In en, this message translates to:
  /// **'payout requests'**
  String get payoutRequests;

  /// No description provided for @marketplaceListingWaitsForReview.
  ///
  /// In en, this message translates to:
  /// **'marketplace listing waits for review'**
  String get marketplaceListingWaitsForReview;

  /// No description provided for @marketplaceListingsWaitForReview.
  ///
  /// In en, this message translates to:
  /// **'marketplace listings wait for review'**
  String get marketplaceListingsWaitForReview;

  /// No description provided for @agentRunFailedRecently.
  ///
  /// In en, this message translates to:
  /// **'agent run failed recently'**
  String get agentRunFailedRecently;

  /// No description provided for @agentRunsFailedRecently.
  ///
  /// In en, this message translates to:
  /// **'agent runs failed recently'**
  String get agentRunsFailedRecently;

  /// No description provided for @deploymentChecksAreWorthALook.
  ///
  /// In en, this message translates to:
  /// **'deployment checks are worth a look'**
  String get deploymentChecksAreWorthALook;

  /// No description provided for @deploymentCheckIsWorthALook.
  ///
  /// In en, this message translates to:
  /// **'deployment check is worth a look'**
  String get deploymentCheckIsWorthALook;

  /// No description provided for @finance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get finance;

  /// No description provided for @payouts.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get payouts;

  /// No description provided for @checks.
  ///
  /// In en, this message translates to:
  /// **'checks'**
  String get checks;

  /// No description provided for @runs2.
  ///
  /// In en, this message translates to:
  /// **'runs'**
  String get runs2;

  /// No description provided for @accounts2.
  ///
  /// In en, this message translates to:
  /// **'accounts'**
  String get accounts2;

  /// No description provided for @projects3.
  ///
  /// In en, this message translates to:
  /// **'projects'**
  String get projects3;

  /// No description provided for @agents3.
  ///
  /// In en, this message translates to:
  /// **'agents'**
  String get agents3;

  /// No description provided for @agent4.
  ///
  /// In en, this message translates to:
  /// **'agent'**
  String get agent4;

  /// No description provided for @platform3.
  ///
  /// In en, this message translates to:
  /// **'platform'**
  String get platform3;

  /// No description provided for @app2.
  ///
  /// In en, this message translates to:
  /// **'app'**
  String get app2;

  /// No description provided for @people3.
  ///
  /// In en, this message translates to:
  /// **'people'**
  String get people3;

  /// No description provided for @collaboration.
  ///
  /// In en, this message translates to:
  /// **'collaboration'**
  String get collaboration;

  /// No description provided for @research2.
  ///
  /// In en, this message translates to:
  /// **'research'**
  String get research2;

  /// No description provided for @spent3.
  ///
  /// In en, this message translates to:
  /// **'spent'**
  String get spent3;

  /// No description provided for @margin.
  ///
  /// In en, this message translates to:
  /// **'margin'**
  String get margin;

  /// No description provided for @balanceMismatch.
  ///
  /// In en, this message translates to:
  /// **'balance mismatch'**
  String get balanceMismatch;

  /// No description provided for @waiting3.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get waiting3;

  /// No description provided for @refunds.
  ///
  /// In en, this message translates to:
  /// **'refunds'**
  String get refunds;

  /// No description provided for @refund2.
  ///
  /// In en, this message translates to:
  /// **'refund'**
  String get refund2;

  /// No description provided for @credited.
  ///
  /// In en, this message translates to:
  /// **'Credited'**
  String get credited;

  /// No description provided for @request2.
  ///
  /// In en, this message translates to:
  /// **'request'**
  String get request2;

  /// No description provided for @requests2.
  ///
  /// In en, this message translates to:
  /// **'requests'**
  String get requests2;

  /// No description provided for @rejected2.
  ///
  /// In en, this message translates to:
  /// **'rejected'**
  String get rejected2;

  /// No description provided for @bank2.
  ///
  /// In en, this message translates to:
  /// **'bank'**
  String get bank2;

  /// No description provided for @externalLabel2.
  ///
  /// In en, this message translates to:
  /// **'external'**
  String get externalLabel2;

  /// No description provided for @enabled2.
  ///
  /// In en, this message translates to:
  /// **'enabled'**
  String get enabled2;

  /// No description provided for @partlyInEffectMemoriesAreLearned.
  ///
  /// In en, this message translates to:
  /// **'Partly in effect: memories are learned but not recalled.'**
  String get partlyInEffectMemoriesAreLearned;

  /// No description provided for @checkNeedsFixing.
  ///
  /// In en, this message translates to:
  /// **'check needs fixing'**
  String get checkNeedsFixing;

  /// No description provided for @checksNeedFixing.
  ///
  /// In en, this message translates to:
  /// **'checks need fixing'**
  String get checksNeedFixing;

  /// No description provided for @reCheck.
  ///
  /// In en, this message translates to:
  /// **'Re-check'**
  String get reCheck;

  /// No description provided for @healthy2.
  ///
  /// In en, this message translates to:
  /// **'healthy'**
  String get healthy2;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @unset.
  ///
  /// In en, this message translates to:
  /// **'Unset'**
  String get unset;

  /// No description provided for @goroutines.
  ///
  /// In en, this message translates to:
  /// **'goroutines'**
  String get goroutines;

  /// No description provided for @cores.
  ///
  /// In en, this message translates to:
  /// **'cores'**
  String get cores;

  /// No description provided for @unreachable.
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get unreachable;

  /// No description provided for @central.
  ///
  /// In en, this message translates to:
  /// **'central'**
  String get central;

  /// No description provided for @lines.
  ///
  /// In en, this message translates to:
  /// **'lines'**
  String get lines;

  /// No description provided for @machines.
  ///
  /// In en, this message translates to:
  /// **'machines'**
  String get machines;

  /// No description provided for @orphan.
  ///
  /// In en, this message translates to:
  /// **'orphan'**
  String get orphan;

  /// No description provided for @storage2.
  ///
  /// In en, this message translates to:
  /// **'storage'**
  String get storage2;

  /// No description provided for @volumes2.
  ///
  /// In en, this message translates to:
  /// **'volumes'**
  String get volumes2;

  /// No description provided for @min4.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get min4;

  /// No description provided for @fix.
  ///
  /// In en, this message translates to:
  /// **'Fix:'**
  String get fix;

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'load'**
  String get load;

  /// No description provided for @issue.
  ///
  /// In en, this message translates to:
  /// **'issue'**
  String get issue;

  /// No description provided for @issues.
  ///
  /// In en, this message translates to:
  /// **'issues'**
  String get issues;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'auto'**
  String get auto;

  /// No description provided for @hour2.
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get hour2;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get day;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// No description provided for @messagesCountPlural.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String messagesCountPlural(num count);

  /// No description provided for @appsSitHereAsWidgetsOpen.
  ///
  /// In en, this message translates to:
  /// **'Apps sit here as widgets. Open one and it floats over the workspace.'**
  String get appsSitHereAsWidgetsOpen;

  /// No description provided for @appResultsOpenHereAsWidgets.
  ///
  /// In en, this message translates to:
  /// **'App results open here as widgets. Ask an agent, or open an app from the library.'**
  String get appResultsOpenHereAsWidgets;

  /// No description provided for @moderator.
  ///
  /// In en, this message translates to:
  /// **'Moderator'**
  String get moderator;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guest;

  /// No description provided for @viewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get viewer;

  /// No description provided for @editor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get editor;

  /// No description provided for @modelPriceInOut.
  ///
  /// In en, this message translates to:
  /// **'{input} in · {output} out / 1M'**
  String modelPriceInOut(Object input, Object output);

  /// No description provided for @modelPricePerMillionTokens.
  ///
  /// In en, this message translates to:
  /// **'{price} / 1M tokens'**
  String modelPricePerMillionTokens(Object price);

  /// No description provided for @pricePerImage.
  ///
  /// In en, this message translates to:
  /// **'{price} / image'**
  String pricePerImage(Object price);

  /// No description provided for @embedding.
  ///
  /// In en, this message translates to:
  /// **'Embedding'**
  String get embedding;

  /// No description provided for @speech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get speech;

  /// No description provided for @transcription.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get transcription;

  /// No description provided for @rerank.
  ///
  /// In en, this message translates to:
  /// **'Rerank'**
  String get rerank;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
