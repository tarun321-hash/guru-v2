// // lib/Screen/home.dart


// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:guru/Screen/add.dart';
// import 'package:guru/Screen/withdraw.dart';
// import 'package:guru/Screen/login.dart';
// import 'package:guru/Screen/running.dart';
// import 'package:sizer/sizer.dart';
// import 'package:guru/Screen/passbook.dart';
// import 'package:guru/Screen/results.dart';
// import 'package:guru/Screen/myaccount.dart';
// import 'package:intl/intl.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:guru/Screen/game_rates.dart';
// import 'package:share_plus/share_plus.dart'; // <--- Add this import
// import 'package:path_provider/path_provider.dart'; // To get temp folder
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:cached_network_image/cached_network_image.dart';

// import 'package:flutter/services.dart';
// import 'package:share_plus/share_plus.dart';




// class HomeScreen extends StatefulWidget {
//   final String mobile;
//   const HomeScreen({Key? key, required this.mobile}) : super(key: key);

//   @override
//   _HomeScreenState createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> 
// with WidgetsBindingObserver  {
 

//   static const String gamesUrl   = 'https://gurujionline.shop/games_api.php';
//   static const String balanceFetchUrl = 'https://gurujionline.shop/get_balance_api.php';
//   static const String balanceAddUrl   = 'https://gurujionline.shop/add_wallet_api.php';
//   static const String gamesSseUrl = 'https://gurujionline.shop/games_sse.php';
//   static const String appSettingsUrl = 'https://gurujionline.shop/app_settings_api.php'; // NEW
//   DateTime? _lastFetchTime;
// static const _cacheDuration = Duration(seconds: 30);
// // Cache keys
// static const String _cacheKeyGames = 'cached_games_data';
// static const String _cacheKeyBalance = 'cached_balance_data';
// static const String _cacheKeySettings = 'cached_settings_data';
// static const String _cacheKeyDrawerLinks = 'cached_drawer_links';
// static const String _cacheTimestamp = '_timestamp';



//   List<Game> _games          = [];
//   bool       _loadingGames   = false;
//   double     _balance        = 0.0;
//   bool       _loadingBalance = false;
//   bool _logoImageLoaded = false;
//   bool _initialLoading = true; 

//   // NEW: App settings variables
//   // NEW: App settings variables
// String _appName = '';  // ← Empty, will load from API
// String _appLogoUrl = '';  // ← Empty, will load from API
// String _whatsappNumber = '';  // ← Empty, will load from API
// String _telegramUsername = '';  // ← Empty, will load from API
// bool _settingsLoaded = false;
// String _bannerImageUrl = '';
// String _bannerLinkUrl = '';
// bool _bannerEnabled = true;


  

 

//   late final ScrollController _scrollController;
//  late final HttpClient _sseClient;
//  bool _sseActive = true; 

// // --- NEW VARIABLES FOR DRAWER LINKS ---
//   String _howToPlayLink = '';
//   String _fullChartLink = '';

//   Future _fetchDrawerLinks() async {
//   try {
//     String howToPlay = '';
//     String fullChart = '';
    
//     // Fetch How to Play
//     final htpResp = await http.get(Uri.parse('https://gurujionline.shop/how-to-play.php'));
//     if (htpResp.statusCode == 200) {
//       final json = jsonDecode(htpResp.body);
//       if (json['status'] == true) {
//         howToPlay = json['link'];
//         if (mounted) setState(() => _howToPlayLink = howToPlay);
//       }
//     }
    
//     // Fetch Full Chart
//     final fcResp = await http.get(Uri.parse('https://gurujionline.shop/full-chart.php'));
//     if (fcResp.statusCode == 200) {
//       final json = jsonDecode(fcResp.body);
//       if (json['status'] == true) {
//         fullChart = json['link'];
//         if (mounted) setState(() => _fullChartLink = fullChart);
//       }
//     }
    
//     // ✅ CACHE DRAWER LINKS
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(_cacheKeyDrawerLinks, jsonEncode({
//       'how_to_play': howToPlay,
//       'full_chart': fullChart,
//     }));
//   } catch (_) {}
// }


//   // Helper to open URLs
//   Future<void> _launchURL(String url) async {
//     if (url.isEmpty) return;
//     final uri = Uri.parse(url);
//     try {
//       if (await canLaunchUrl(uri)) {
//         await launchUrl(uri, mode: LaunchMode.externalApplication);
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open link')));
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error opening link')));
//     }
//   }




//   Future<void> _refreshAll() async {
//     await Future.wait([
//       _fetchAppSettings(), 
//       _fetchBalance(), 
//       _fetchGames(),
//       _fetchDrawerLinks() // <--- ADD THIS LINE
//     ]);
//   }


// @override
// void initState() {
//   super.initState();
//   WidgetsBinding.instance.addObserver(this);
//   _scrollController = ScrollController();
//   _sseClient = HttpClient();
  
//   // ✅ Load critical data and hide loader when done
//   _loadInitialData();
  
//   // ✅ Delay SSE by 3 seconds to let initial load complete
//   Future.delayed(const Duration(seconds: 3), () {
//     if (mounted) _listenForSse();
//   });
// }

// // ✅ NEW METHOD: Load initial data
// // ✅ NEW METHOD: Load initial data from cache first, then API
// Future _loadInitialData() async {
//   // Load ALL data from cache FIRST (instant display)
//   await _loadAllFromCache();
  
//   // Then fetch fresh data in background
//   await Future.wait([
//     _fetchAppSettings(),
//     _fetchBalance(),
//     _fetchGames(),
//   ]);
  
//   // Load drawer links in background (non-critical)
//   _fetchDrawerLinks();
  
//   // Hide loader immediately after cache load
//   if (mounted) {
//     setState(() => _initialLoading = false);
//   }
// }

// // ✅ Load all cached data
// Future _loadAllFromCache() async {
//   try {
//     final prefs = await SharedPreferences.getInstance();
    
//     // Load cached games
//     final cachedGames = prefs.getString(_cacheKeyGames);
//     if (cachedGames != null) {
//       final List decoded = jsonDecode(cachedGames);
//       _games = decoded.map((j) => Game.fromJson(j as Map<String, dynamic>)).toList();
//     }
    
//     // Load cached balance
//     final cachedBalance = prefs.getDouble(_cacheKeyBalance);
//     if (cachedBalance != null) {
//       _balance = cachedBalance;
//     }
    
//     // Load cached settings
//     final cachedSettings = prefs.getString(_cacheKeySettings);
//     if (cachedSettings != null) {
//       final Map<String, dynamic> settings = jsonDecode(cachedSettings);
//       _appName = settings['app_name'] ?? 'SAI ONLINE';
//       _appLogoUrl = settings['app_logo_url'] ?? '';
//       _whatsappNumber = settings['whatsapp_number'] ?? '6722811610';
//       _telegramUsername = settings['telegram_username'] ?? 'Sai666624';
//       _bannerImageUrl = settings['banner_image_url'] ?? '';
//       _bannerLinkUrl = settings['banner_link_url'] ?? '';
//       _bannerEnabled = settings['banner_enabled'] ?? true;
//       _settingsLoaded = true;
//     }
    
//     // Load cached drawer links
//     final cachedDrawerLinks = prefs.getString(_cacheKeyDrawerLinks);
//     if (cachedDrawerLinks != null) {
//       final Map<String, dynamic> links = jsonDecode(cachedDrawerLinks);
//       _howToPlayLink = links['how_to_play'] ?? '';
//       _fullChartLink = links['full_chart'] ?? '';
//     }
    
//     // Update UI with cached data
//     if (mounted) {
//       setState(() {});
//     }
//   } catch (e) {
//     debugPrint('Cache load error: $e');
//   }
// }




// @override
// void dispose() {
//   WidgetsBinding.instance.removeObserver(this); 
//   _sseActive = false;
//   _sseClient.close(force: true);
//   _scrollController.dispose(); 
//   super.dispose();
// }

// @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed) {
//       _refreshAll();  // ← whenever the app comes back into foreground
//     }
//   }




  


//  Future<void> _fetchAppSettings() async {
//   try {
//     // Add timestamp to prevent caching
//     final uri = Uri.parse('$appSettingsUrl?t=${DateTime.now().millisecondsSinceEpoch}');
//     final response = await http.get(uri);
    
//     if (response.statusCode == 200) {
//       final data = jsonDecode(response.body) as Map<String, dynamic>;
//       if (data['success'] == true && mounted) {
//   final settings = data['data'] as Map<String, dynamic>;
//   setState(() {
//     _appName = settings['app_name'] ?? 'Sai';
//     _appLogoUrl = settings['app_logo_url'] ?? '';
//     _whatsappNumber = settings['whatsapp_number'] ?? '6722811610';
//     _telegramUsername = settings['telegram_username'] ?? 'Sai666624';
//     _bannerImageUrl = settings['banner_image_url'] ?? '';
//     _bannerLinkUrl = settings['banner_link_url'] ?? '';
//     _bannerEnabled = (settings['banner_enabled'] ?? '1') == '1';
//     _settingsLoaded = true;
//   });
  
//   // ✅ CACHE SETTINGS
//   final prefs = await SharedPreferences.getInstance();
//   await prefs.setString(_cacheKeySettings, jsonEncode(settings));
// }

//     }
//   } catch (e) {
//     // Set defaults if fetch fails
//     if (mounted) {
//       setState(() {
//         _appName = 'Sai';
//         _appLogoUrl = 'assets/logo.jpeg';
//         _whatsappNumber = '6722811610';
//         _telegramUsername = 'Sai666624';
//         _settingsLoaded = true;
//       });
//     }
//   }
// }



//   void _showGameTimeDialog(Game g) {
//   final weekday = DateFormat('EEEE').format(DateTime.now());
//   showDialog(
//     context: context,
//     barrierDismissible: true,
//     builder: (_) => Dialog(
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//       ),
//       insetPadding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             // — Header —
//             Row(
//               children: [
//                 Expanded(
//                   child: Text(g.gameName,
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                           fontSize: 20.sp,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.deepOrange)),
//                 ),
//                 IconButton(
//                   icon: Icon(Icons.close, color: Colors.grey),
//                   onPressed: () => Navigator.pop(context),
//                 )
//               ],
//             ),
//             SizedBox(height: 4),
//             Text(weekday,
//                 style: TextStyle(fontSize: 17.sp, color: Colors.black54)),
//             SizedBox(height: 8),
//             Text(g.statusText,
//                 style: TextStyle(
//                     fontSize: 16.sp,
//                     color: g.disabled ? Colors.red : Colors.green)),
//             SizedBox(height: 16),

//             // — Body: two bordered panels —
//             Row(
//               children: [
//                 _buildTimePanel(
//                   title: 'Open',
//                   resultLabel: 'OPEN RESULT TIME',
//                   resultValue: g.open,
//                   bidLabel: 'OPEN BID LAST TIME',
//                   bidValue: g.openBidLast,
//                 ),
//                 SizedBox(width: 4.w),
//                 _buildTimePanel(
//                   title: 'Close',
//                   resultLabel: 'CLOSE RESULT TIME',
//                   resultValue: g.close,
//                   bidLabel: 'CLOSE BID LAST TIME',
//                   bidValue: g.closeBidLast,
//                 ),
//               ],
//             ),
//             SizedBox(height: 20),

//             // — OK button —
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.deepOrange,
//                   shape: StadiumBorder(),
//                   padding: const EdgeInsets.symmetric(vertical: 12),
//                 ),
//                 onPressed: () => Navigator.pop(context),
//                 child: Text('OK', style: TextStyle(fontSize: 16.sp, color: Colors.white,),),  
//               ),
//             ),
//           ],
//         ),
//       ),
//     ),
//   );
// }

// /// helper to reduce duplication
// Widget _buildTimePanel({
//   required String title,
//   required String resultLabel,
//   required String resultValue,
//   required String bidLabel,
//   required String bidValue,
// }) {
//   return Expanded(
//     child: Container(
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.deepOrange, width: 1.5),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         children: [
//           Text(title,
//               style: TextStyle(
//                   fontSize: 14.sp,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.deepOrange)),
//           const Divider(color: Colors.deepOrange, thickness: 1),
//           Text(resultLabel,
//               style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600)),
//           SizedBox(height: 4),
//           Text(resultValue, style: TextStyle(fontSize: 15.sp)),
//           SizedBox(height: 8),
//           Text(bidLabel,
//               style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600)),
//           SizedBox(height: 4),
//           Text(bidValue, style: TextStyle(fontSize: 15.sp)),
//         ],
//       ),
//     ),
//   );
// }



//   Future<void> _fetchBalance() async {
//   // ✅ Don't setState if balance already loaded
//   if (mounted && _balance == 0.0) {
//     setState(() => _loadingBalance = true);
//   }
  
//   try {
//     final uri = Uri.parse(
//       '$balanceFetchUrl?mobile=${widget.mobile}&t=${DateTime.now().millisecondsSinceEpoch}'
//     );
    
//     final resp = await http.get(uri).timeout(
//       const Duration(seconds: 5),
//     );
    
//     final data = jsonDecode(resp.body) as Map<String, dynamic>;
//     if (resp.statusCode == 200 && data['success'] == true && mounted) {
//   final double newBalance = (data['data']['balance'] as num).toDouble();
//   setState(() {
//     _balance = newBalance;
//     _loadingBalance = false;
//   });
  
//   // ✅ CACHE BALANCE
//   final prefs = await SharedPreferences.getInstance();
//   await prefs.setDouble(_cacheKeyBalance, newBalance);
//   return;
// }

//   } catch (e) {
//     debugPrint('Error fetching balance: $e');
//   }
  
//   if (mounted) {
//     setState(() => _loadingBalance = false);
//   }
// }





//   Future<void> _fetchGames() async {
//   // ✅ Don't show loader if we already have games
//   if (_games.isEmpty && mounted) {
//     setState(() => _loadingGames = true);
//   }
  
//   try {
//     final resp = await http.post(
//       Uri.parse(gamesUrl),
//       headers: {'Content-Type': 'application/json'},
//       body: jsonEncode({'mobile': widget.mobile}),
//     ).timeout(
//       const Duration(seconds: 8), // ✅ Add timeout
//       onTimeout: () => throw Exception('Request timeout'),
//     );
    
//     if (resp.statusCode == 200) {
//       final data = jsonDecode(resp.body) as Map<String, dynamic>;
//       if (data['success'] == true && mounted) {
//   final newGames = (data['data'] as List)
//       .map((j) => Game.fromJson(j as Map<String, dynamic>))
//       .toList();
//   setState(() {
//     _games = newGames;
//     _loadingGames = false;
//   });
  
//   // ✅ CACHE GAMES
//   final prefs = await SharedPreferences.getInstance();
//   final gamesJson = newGames.map((g) => {
//     'game_id': g.gameId,
//     'game_name': g.gameName,
//     'game_number': g.gameNumber,
//     'open': g.open,
//     'close': g.close,
//     'open_bid_last': g.openBidLast,
//     'close_bid_last': g.closeBidLast,
//     'status_text': g.statusText,
//     'disabled': g.disabled,
//   }).toList();
//   await prefs.setString(_cacheKeyGames, jsonEncode(gamesJson));
//   return;
// }

//     }
//   } catch (e) {
//     debugPrint('Error fetching games: $e');
//   }
  
//   if (mounted) {
//     setState(() => _loadingGames = false);
//   }
// }




//   Widget _buildBannerWidget() {
//   return GestureDetector(
//     onTap: () async {
//       if (_bannerLinkUrl.isNotEmpty) {
//         final uri = Uri.parse(_bannerLinkUrl);
//         if (await canLaunchUrl(uri)) {
//           await launchUrl(uri, mode: LaunchMode.externalApplication);
//         }
//       }
//     },
//     child: Container(
//       margin: EdgeInsets.symmetric(horizontal: 4.w),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.1),
//             blurRadius: 8,
//             offset: Offset(0, 4),
//           ),
//         ],
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(12),
//         child: Image.network(
//           _bannerImageUrl,
//           width: double.infinity,
//           height: 150,
//           fit: BoxFit.cover,
//           loadingBuilder: (context, child, loadingProgress) {
//             if (loadingProgress == null) return child;
//             return Container(
//               width: double.infinity,
//               height: 150,
//               color: Colors.grey[200],
//               child: Center(
//                 child: CircularProgressIndicator(
//                   color: Colors.deepOrange,
//                   value: loadingProgress.expectedTotalBytes != null
//                       ? loadingProgress.cumulativeBytesLoaded /
//                           loadingProgress.expectedTotalBytes!
//                       : null,
//                 ),
//               ),
//             );
//           },
//           errorBuilder: (context, error, stackTrace) {
//             return SizedBox.shrink(); // Hide if image fails to load
//           },
//         ),
//       ),
//     ),
//   );
// }

// // 🔌 Native channel to get APK path (must match MainActivity)
// static const MethodChannel _apkChannel = MethodChannel('guru/apk_share');

// // 🔄 Share installed APK
// Future _shareApp() async {
//   if (!Platform.isAndroid) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('APK sharing is available only on Android.')),
//     );
//     return;
//   }

//   try {
//     final String? apkPath = await _apkChannel.invokeMethod('getApkPath');
    
//     if (apkPath == null || apkPath.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Could not find app file to share.')),
//       );
//       return;
//     }

//     await Share.shareXFiles(
//       [XFile(apkPath)],
//       text: 'Install Guru Game App using this APK.',
//     );
//   } on PlatformException catch (e) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Error sharing app: ${e.message}')),
//     );
//   } catch (e) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Unexpected error while sharing app.')),
//     );
//   }
// }


// Future<void> _listenForSse() async {
//   while (_sseActive) {
//     try {
//       final req = await _sseClient.getUrl(Uri.parse(gamesSseUrl));
//       req.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
//       final resp = await req.close();

//       String? lastEvent;
//       await for (var line in resp
//           .transform(utf8.decoder)
//           .transform(const LineSplitter())) {
//         if (!_sseActive) break;

//         if (line.startsWith('event: ')) {
//           lastEvent = line.substring(7).trim();
//         } else if (line.startsWith('data: ') && lastEvent == 'games') {
//           final payload = line.substring(6);
//           final updated = (jsonDecode(payload) as List)
//               .cast<Map<String, dynamic>>()
//               .map((j) => Game.fromJson(j))
//               .toList();

//           if (mounted) {
//             setState(() {
//               _games = updated;
//               _loadingGames = false;
//             });
//           }
          
//         }
//         if (line.isEmpty) lastEvent = null;
//       }
//     } catch (_) {
//       await Future.delayed(const Duration(seconds: 5));
//     }
//   }
// }

// // new helper that skips the spinner
// // Future<void> _updateBalanceSilently() async {
// //   try {
// //     final resp = await http.post(
// //       Uri.parse(balanceUrl),
// //       headers: {'Content-Type': 'application/json'},
// //       body: jsonEncode({'mobile': widget.mobile}),
// //     );
// //     if (resp.statusCode == 200) {
// //       final d = jsonDecode(resp.body) as Map<String, dynamic>;
// //       if (d['success'] == true && mounted) {
// //         setState(() {
// //           _balance = (d['data']['balance'] as num).toDouble();
// //         });
// //       }
// //     }
// //   } catch (error) {
// //   // intentionally ignore any error that happened above
// // }
// // }




//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       drawerEnableOpenDragGesture: true,
//       drawer: SizedBox(
//   width: MediaQuery.of(context).size.width * 0.75,
//   child: Drawer(
//     child: ListView(
//       padding: EdgeInsets.zero,
//       children: [
//         // Original, full-width curved header:
//         DrawerHeader(
//   decoration: BoxDecoration(
//     color: Colors.deepOrange,
//     borderRadius: const BorderRadius.vertical(
//       bottom: Radius.circular(24),
//     ),
//   ),
//   child: Column(
//     mainAxisAlignment: MainAxisAlignment.center,
//     mainAxisSize: MainAxisSize.min,
//     children: [
//       // ✅ INSTANT LOADING - NO LOADER SHOWN
//       // Inside DrawerHeader Column children:
// ClipOval(
//   child: Container(
//     width: 80,
//     height: 80,
//     color: Colors.white,
//     child: _settingsLoaded && _appLogoUrl.isNotEmpty && _appLogoUrl.startsWith('http')
//       ? CachedNetworkImage(
//           imageUrl: _appLogoUrl,
//           width: 80,
//           height: 80,
//           fit: BoxFit.cover,
//           // ✅ Show asset immediately, NO loader
//           placeholder: (context, url) => Image.asset(
//             'assets/logo.jpeg',
//             width: 80,
//             height: 80,
//             fit: BoxFit.cover,
//           ),
//           errorWidget: (context, url, error) => Image.asset(
//             'assets/logo.jpeg',
//             width: 80,
//             height: 80,
//             fit: BoxFit.cover,
//           ),
//           // ✅ Optimize cache
//           memCacheHeight: 160,
//           memCacheWidth: 160,
//           maxHeightDiskCache: 160,
//           maxWidthDiskCache: 160,
//           // ✅ Load instantly from cache
//           fadeInDuration: Duration.zero, // NO fade animation
//           fadeOutDuration: Duration.zero,
//         )
//       : Image.asset(
//           _settingsLoaded && _appLogoUrl.isNotEmpty 
//             ? _appLogoUrl 
//             : 'assets/logo.jpeg',
//           width: 80,
//           height: 80,
//           fit: BoxFit.cover,
//         ),
//   ),
// ),

//       SizedBox(height: 2.h),
//       Flexible(
//         child: Text(
//           _settingsLoaded && _appName.isNotEmpty ? _appName : 'SAI ONLINE',
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: 20.sp,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       ),
//     ],
//   ),
// ),



//         // My Account
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.person, color: Colors.white),
//           ),
//           title: Text(
//             'My Profile',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             await Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => MyAccountPage(mobile: widget.mobile),
//               ),
              
//             );
//             _refreshAll();
//           },
//         ),

//         // Results
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.bar_chart, color: Colors.white),
//           ),
//           title: Text(
//             'My Game History',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             await Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => ResultsPage(mobile: widget.mobile),
//               ),
              
//             );
//             _refreshAll();
//           },
//         ),

//         ListTile(
//   leading: CircleAvatar(
//     backgroundColor: Colors.deepOrange,
//     child: Icon(Icons.attach_money, color: Colors.white),
//   ),
//   title: Text(
//     'Game Rates',
//     style: TextStyle(
//       color: Colors.deepOrange,
//       fontSize: 16.sp,
//       fontWeight: FontWeight.w600,
//     ),
//   ),
//   onTap: () async {
//     await Navigator.of(context).push(
//       MaterialPageRoute(builder: (_) => GameRatesPage()),
//     );
//     _refreshAll();
//   },
// ),


//         // Wallet
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.account_balance_wallet, color: Colors.white),
//           ),
//           title: Text(
//             'Wallet',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             await Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => AddWalletScreen(mobile: widget.mobile),
//               ),
              
//             );
//             _refreshAll();
//           },
//         ),

//         // Passbook
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.account_balance_wallet, color: Colors.white),
//           ),
//           title: Text(
//             'Transaction History',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             await Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => PassbookPage(mobile: widget.mobile),
//               ),
              
//             );
//             _refreshAll();
//           },
//         ),

//         // Withdraw
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.arrow_downward, color: Colors.white),
//           ),
//           title: Text(
//             'Withdraw',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             await Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) =>
//                     WithdrawPointsScreen(mobile: widget.mobile),
//               ),
              
//             );
//             _refreshAll();
//           },
//         ),

//         // --- HOW TO PLAY ---
//         ListTile(
//           leading: const CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.play_circle_fill, color: Colors.white),
//           ),
//           title: Text(
//             'How to Play',
//             style: TextStyle(color: Colors.deepOrange, fontSize: 16.sp, fontWeight: FontWeight.w600),
//           ),
//           onTap: () {
//             Navigator.pop(context); // Close drawer
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => const LinksListScreen(
//                   title: 'How to Play',
//                   // Make sure this matches your uploaded API file name
//                   apiUrl: 'https://gurujionline.shop/get_how_to_play.php',
//                   isFullChart: false,
//                 ),
//               ),
//             );
//           },
//         ),

//         // --- FULL CHART ---
//         ListTile(
//           leading: const CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.table_chart, color: Colors.white),
//           ),
//           title: Text(
//             'Full Chart',
//             style: TextStyle(color: Colors.deepOrange, fontSize: 16.sp, fontWeight: FontWeight.w600),
//           ),
//           onTap: () {
//             Navigator.pop(context); // Close drawer
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => const LinksListScreen(
//                   title: 'Full Charts',
//                   // Make sure this matches your uploaded API file name
//                   apiUrl: 'https://gurujionline.shop/get_full_charts.php',
//                   isFullChart: true, 
//                 ),
//               ),
//             );
//           },
//         ),

//         // --- NEW SHARE OPTION START ---
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.share, color: Colors.white),
//           ),
//           title: Text(
//             'Share App',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () {
//             Navigator.pop(context); // Close Drawer
//             _shareApp(); // Call the new instant share function
//           },
//         ),
//         // --- NEW SHARE OPTION END ---

//         const Divider(),

//         // Log Out
//         ListTile(
//           leading: CircleAvatar(
//             backgroundColor: Colors.deepOrange,
//             child: Icon(Icons.logout, color: Colors.white),
//           ),
//           title: Text(
//             'Log Out',
//             style: TextStyle(
//               color: Colors.deepOrange,
//               fontSize: 16.sp,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           onTap: () async {
//             final prefs = await SharedPreferences.getInstance();
//   await prefs.setBool('isLoggedIn', false); // <--- CRITICAL: Clear the flag
//             await Navigator.of(context).pushReplacement(
//               MaterialPageRoute(builder: (_) => LoginPage()),
//             );
//             _refreshAll();
//           },
//         ),
//       ],
//     ),
//   ),
// ),


//       appBar: AppBar(
//         backgroundColor: Colors.deepOrange,
//         leading: Builder(builder: (ctx) {
//           return IconButton(
//             icon: const Icon(Icons.menu, color: Colors.white),
//             onPressed: () => Scaffold.of(ctx).openDrawer(),
//           );
//         }),
//         title: Text(
//   _settingsLoaded && _appName.isNotEmpty ? _appName : 'Loading...',
//   style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
// ),

//         actions: [
//           // Stack(children: [
//           //   IconButton(
//           //     icon: const Icon(Icons.notifications, color: Colors.white),
//           //     onPressed: () {},
//           //   ),
//           //   Positioned(
//           //     right: 8,
//           //     top: 8,
//           //     child: Container(
//           //       padding: const EdgeInsets.all(2),
//           //       decoration: const BoxDecoration(
//           //           color: Colors.white, shape: BoxShape.circle),
//           //       child: const Text('3',
//           //           style: TextStyle(
//           //               color: Color(0xFFE80800),
//           //               fontSize: 12,
//           //               fontWeight: FontWeight.bold)),
//           //     ),
//           //   ),
//           // ]),
//           Padding(
//             padding: const EdgeInsets.only(right: 16),
//             child: _loadingBalance
//                 ? const SizedBox(
//                     width: 24,
//                     height: 24,
//                     child: CircularProgressIndicator(
//                         strokeWidth: 2, color: Colors.white),
//                   )
//                 : Row(children: [
//                     const Icon(Icons.account_balance_wallet,
//                         color: Colors.white),
//                     const SizedBox(width: 4),
//                     Text(
//                       _balance.toStringAsFixed(2),
//                       style: const TextStyle(
//                           color: Colors.white, fontWeight: FontWeight.bold),
//                     ),
//                   ]),
//           ),
//         ],
//       ),

//       body: Stack(
//         children: [
//           // ─────────────────────────────────────────────────────────────────────────
//           // 1) The pull-to-refresh + scrollable list
//           // ─────────────────────────────────────────────────────────────────────────
//           RefreshIndicator(
//             onRefresh: _refreshAll,
//             color: const Color(0xFFE80800),
//             child: ListView(
//               controller: _scrollController,
//               physics: const AlwaysScrollableScrollPhysics(),
//               padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 2.w),
//               children: [
//                 // your two big buttons row
//                 _buildTopSection(),

//                 SizedBox(height: 2.h),

//                 // your WhatsApp / Telegram row
//                 ContactRow(
//   whatsappNumber: _whatsappNumber,
//   telegramUsername: _telegramUsername,
// ),

// SizedBox(height: 2.h),

// // Banner Section
// if (_bannerEnabled && _bannerImageUrl.isNotEmpty)
//   _buildBannerWidget(),

// SizedBox(height: 3.h),


//                 // loading‐in‐list indicator (optional)
                

//                 // empty state
//                 if (!_loadingGames && _games.isEmpty)
//                   Padding(
//                     padding: EdgeInsets.only(top: 4.h),
//                     child: Center(
//                       child: Text(
//                         'No games available',
//                         style: TextStyle(
//                           fontSize: 16.sp,
//                           color: Colors.black54,
//                         ),
//                       ),
//                     ),
//                   ),

//                 // game cards
//                 if (!_loadingGames && _games.isNotEmpty)
//                   ..._games.map((g) {
//                     return Padding(
//                       padding: EdgeInsets.only(bottom: 2.h),
//                       child: _buildGameCard(
//                         title:       g.gameName,
//                         result:      g.gameNumber,
//                         status:      g.statusText,
//                         statusColor: g.disabled ? Colors.red : Colors.green,
//                         disabled:    g.disabled,
//                         onPlayGame: () async {
//                           if (g.disabled) {
//                             ScaffoldMessenger.of(context).showSnackBar(
//                               const SnackBar(content: Text('Game is closed')),
//                             );
//                           } else {
//                             await Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (_) => GameSelectionPage(
//                                   gameId:     g.gameId,
//                                   gameNumber: g.gameNumber,
//                                   mobile:     widget.mobile,
//                                 ),
//                               ),
//                             );
//                             _refreshAll();
//                           }
//                         },
//                         onChart: () => _showGameTimeDialog(g),
//                       ),
//                     );
//                   }).toList(),
//               ],
//             ),
//           ),

//           // ─────────────────────────────────────────────────────────────────────────
//           // 2) FULL-SCREEN LOADER OVERLAY when either balance OR games are loading
//           // ─────────────────────────────────────────────────────────────────────────
//   //         if (_loadingBalance || _loadingGames)
//   // Positioned.fill(
//   //   child: Container(
//   //     color: Colors.black26, // ✅ Lighter - was Colors.black38
//   //     child: const Center(
//   //       child: CircularProgressIndicator(
//   //         color: Colors.deepOrange, // ✅ Match your theme
//   //         strokeWidth: 3,
//   //       ),
//   //     ),
//   //   ),
//   // ),
//   // ✅ INITIAL PAGE LOADER - Shows only on first load
// if (_initialLoading)
//   Positioned.fill(
//     child: Container(
//       color: Colors.white,
//       child: const Center(
//         child: CircularProgressIndicator(
//           color: Colors.deepOrange,
//           strokeWidth: 3,
//         ),
//       ),
//     ),
//   ),


//         ],
//       ),
//     );
//   }

//   ListTile _buildDrawerItem({
//     required IconData icon,
//     required String text,
//     required VoidCallback onTap,
//   }) =>
//       ListTile(
//   leading: CircleAvatar(
//     backgroundColor: Colors.deepOrange,
//     child: Icon(
//       icon,
//       color: Colors.white,
//     ),
//   ),
//   title: Text(
//     text,
//     style: TextStyle(
//       fontSize: 16.sp,
//       fontWeight: FontWeight.w600,
//       color: Colors.white,
//       overflow: TextOverflow.ellipsis,
//     ),
//   ),
//   onTap: onTap,
// );


//     Widget _buildTopSection() => Padding(
//   padding: const EdgeInsets.all(8),
//   child: Row(children: [
//     Expanded(
//       child: _buildTopButton(
//   icon: Icons.add,
//   label: 'Add Points',
//   onTap: () async {
//     // 1) push to your add-funds screen and await the amount added
//     final double? addedAmount = await Navigator.push<double?>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => AddWalletScreen(mobile: widget.mobile),
//       ),
//     );

//     // 2) only hit your add_wallet_api if they actually added something
//     if (addedAmount != null && addedAmount > 0) {
//       try {
//         await http.post(
//           Uri.parse(balanceAddUrl),  // your add endpoint
//           headers: {'Content-Type': 'application/json'},
//           body: jsonEncode({
//             'mobile': widget.mobile,
//             'amount': addedAmount,
//           }),
//         );
//       } catch (e) {
//         // handle error (e.g. show snackbar)
//       }
//     }

//     // 3) finally, just fetch the latest balance & games
//     _refreshAll();
//   },
// ),

//     ),
//     SizedBox(width: 8.w),
//     Expanded(
//       child: _buildTopButton(
//         icon: Icons.arrow_downward,
//         label: 'Withdraw',
//         onTap: () async {
//           await Navigator.push(
//             context,
//             MaterialPageRoute(builder: (_) => WithdrawPointsScreen(mobile: widget.mobile)),
//           );
//           _refreshAll();
//         },
//       ),
//     ),
//   ]),
// );



  


//   Widget _buildTopButton({
//   required IconData icon,
//   required String label,
//   required VoidCallback onTap,
// }) =>
//   Material(
//     color: Colors.deepOrange,            // ← now deepOrange
//     borderRadius: BorderRadius.circular(10),
//     child: InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(10),
//       child: Padding(
//         padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 3.w),
//         child: Row(mainAxisSize: MainAxisSize.min, children: [
//           Container(
//             width: 8.w,
//   height: 8.w,
//             decoration: const BoxDecoration(
//               color: Colors.white,
//               shape: BoxShape.circle,
//             ),
//             child: Center(
//               child: Icon(icon, color: Colors.deepOrange, size: 22.sp),
//             ),
//           ),
//           SizedBox(width: 1.w),
//           Text(
//             label,
//             style: TextStyle(
//               color: Colors.white,       // keep text white against deepOrange
//               fontSize: 17.sp,
//               fontWeight: FontWeight.bold,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//         ]),
//       ),
//     ),
//   );


//   Widget _buildGameCard({
//     required String title,
//     required String result,
//     required String status,
//     required Color statusColor,
    
//     required bool disabled,
//     required VoidCallback onPlayGame,
//     required VoidCallback onChart,
//   }) {
//     return Container(
//       margin: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12.sp),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.withOpacity(0.2),
//             spreadRadius: 2,
//             blurRadius: 5,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
      
//     child: Row(
//       children: [
//         // ─── GAME DETAILS (50%) ─────────────────────────────
//         Expanded(
//             flex: 5,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(title,
//                     style: TextStyle(
//                         fontSize: 18.sp, fontWeight: FontWeight.bold)),
//                 SizedBox(height: 0.5.h),
//                 Text(result,
//                     style: TextStyle(
//                         fontSize: 16.sp, color: const Color(0xFF5B0502))),
//                 SizedBox(height: 1.h),
//                 Chip(
//                   label: Text(status,
//                       style: TextStyle(
//                           color: statusColor, fontWeight: FontWeight.w600)),
//                   backgroundColor: statusColor.withOpacity(0.1),
//                   padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 ),
//               ],
//             ),
//           ),

//         SizedBox(width: 2.w),

//         // ─── GAME TIME BUTTON (25%) ─────────────────────────
//         Expanded(
//           flex: 2,
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               IconButton(
//                 iconSize: 30.sp,
//                 icon: Icon(Icons.access_time,
//                     color: disabled ? Colors.grey : Colors.deepOrange),
//                 onPressed: onChart,
//               ),
//               Text('Game Time',
//                   style: TextStyle(
//                       fontSize: 14.sp,
//                       fontWeight: FontWeight.w600,
//                       color: disabled
//                           ? Colors.grey
//                           : Colors.deepOrange)),
//             ],
//           ),
//         ),

        
//         // ─── PLAY GAME BUTTON (25%) ─────────────────────────
//         Expanded(
//           flex: 2,
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               IconButton(
//                 iconSize: 30.sp,
//                 icon: Icon(Icons.play_circle_fill,
//                     color: disabled ? Colors.grey : Colors.deepOrange),
//                 onPressed: onPlayGame,
//               ),
//               Text('Play Game',
//                   style: TextStyle(
//                       fontSize: 14.sp,
//                       fontWeight: FontWeight.w600,
//                       color: disabled
//                           ? Colors.grey
//                           : Colors.deepOrange)),
//             ],
//           ),
//         ),
//       ],
//     ),
  
//     );
//   }
// }


// class ContactRow extends StatelessWidget {
//   final String whatsappNumber;
//   final String telegramUsername;

//   const ContactRow({
//     Key? key,
//     required this.whatsappNumber,
//     required this.telegramUsername,
//   }) : super(key: key);

//   Future<void> _openWhatsApp(BuildContext context) async {
//     final whatsappAppUri = Uri.parse('whatsapp://send?phone=91$whatsappNumber');
//     final whatsappWebUri = Uri.parse('https://wa.me/91$whatsappNumber');

//     try {
//       if (await canLaunchUrl(whatsappAppUri)) {
//         await launchUrl(whatsappAppUri, mode: LaunchMode.externalApplication);
//         return;
//       }
//     } catch (_) {}

//     try {
//       if (await canLaunchUrl(whatsappWebUri)) {
//         await launchUrl(whatsappWebUri, mode: LaunchMode.externalApplication);
//         return;
//       }
//     } catch (_) {}

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Could not open WhatsApp.')),
//     );
//   }

  

//   Future<void> _openTelegram(BuildContext context) async {
//     final telegramAppUri = Uri.parse('tg://resolve?domain=$telegramUsername');
//     final telegramWebUri = Uri.parse('https://t.me/$telegramUsername');

//     try {
//       if (await canLaunchUrl(telegramAppUri)) {
//         await launchUrl(telegramAppUri, mode: LaunchMode.externalApplication);
//         return;
//       }
//     } catch (_) {}

//     try {
//       if (await canLaunchUrl(telegramWebUri)) {
//         await launchUrl(telegramWebUri, mode: LaunchMode.externalApplication);
//         return;
//       }
//     } catch (_) {}

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Could not open Telegram.')),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           GestureDetector(
//             onTap: () => _openWhatsApp(context),
//             child: Row(
//               children: [
//                 Icon(Icons.chat, color: Colors.green, size: 22.sp),
//                 const SizedBox(width: 4),
//                 const Text(
//                   'WhatsApp',
//                   style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
//                 ),
//               ],
//             ),
//           ),
//           SizedBox(width: 20.w),
//           GestureDetector(
//             onTap: () => _openTelegram(context),
//             child: Row(
//               children: [
//                 Icon(Icons.telegram, color: Colors.blue, size: 22.sp),
//                 const SizedBox(width: 4),
//                 const Text(
//                   'Telegram',
//                   style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

  
// }

// // Game model unchanged
// class Game {
//   final int    gameId;
//   final String gameName;
//   final String gameNumber;
//   final String open;           // “Open Result Time”
//   final String close;          // “Close Result Time”
//   final String openBidLast;    // “Open Bid Last Time”
//   final String closeBidLast;   // “Close Bid Last Time”
//   final String statusText;
//   final bool   disabled;

//   Game({
//     required this.gameId,
//     required this.gameName,
//     required this.gameNumber,
//     required this.open,
//     required this.close,
//     required this.openBidLast,
//     required this.closeBidLast,
//     required this.statusText,
//     required this.disabled,
//   });

//   factory Game.fromJson(Map<String, dynamic> j) => Game(
//         gameId:       j['game_id']         as int,
//         gameName:     j['game_name']       as String,
//         gameNumber:   j['game_number'].toString(),
//         open:         j['open']            as String,
//         close:        j['close']           as String,
//         openBidLast:  j['open_bid_last']   as String,
//         closeBidLast: j['close_bid_last']  as String,
//         statusText:   j['status_text']     as String,
//         disabled:     j['disabled']        as bool,
//       );
// }

// /// --- Generic Screen to List Links ---
// class LinksListScreen extends StatefulWidget {
//   final String title;
//   final String apiUrl;
//   final bool isFullChart;

//   const LinksListScreen({
//     Key? key,
//     required this.title,
//     required this.apiUrl,
//     this.isFullChart = false,
//   }) : super(key: key);

//   @override
//   LinksListScreenState createState() => LinksListScreenState();
// }

// class LinksListScreenState extends State<LinksListScreen> {
//   List items = [];
//   bool loading = true;
//   bool hasError = false;
  
//   // ✅ Cache key based on API URL
//   String get _cacheKey => 'links_cache_${widget.apiUrl.hashCode}';

//   @override
//   void initState() {
//     super.initState();
//     _loadData();
//   }

//   // ✅ Load from cache first, then fetch fresh data
//   Future<void> _loadData() async {
//     await _loadFromCache();
//     await fetchItems();
//   }

//   // ✅ Load cached data
//   Future<void> _loadFromCache() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final cachedData = prefs.getString(_cacheKey);
      
//       if (cachedData != null && mounted) {
//         final List decoded = jsonDecode(cachedData);
//         setState(() {
//           items = decoded;
//           loading = false;
//         });
//       }
//     } catch (e) {
//       // Cache load failed, continue
//     }
//   }

//   // ✅ Fetch and cache data
//   Future<void> fetchItems() async {
//     if (mounted) {
//       setState(() {
//         hasError = false;
//       });
//     }
    
//     try {
//       final resp = await http.get(Uri.parse(widget.apiUrl)).timeout(
//         const Duration(seconds: 5),
//       );
      
//       if (resp.statusCode == 200) {
//         final json = jsonDecode(resp.body);
//         if (json['success'] == true) {
//           final List newItems = json['data'];
          
//           // Save to cache
//           final prefs = await SharedPreferences.getInstance();
//           await prefs.setString(_cacheKey, jsonEncode(newItems));
          
//           if (mounted) {
//             setState(() {
//               items = newItems;
//               loading = false;
//               hasError = false;
//             });
//           }
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           loading = false;
//           hasError = items.isEmpty;
//         });
//       }
//     }
//   }

//   Future launch(String url) async {
//     final uri = Uri.parse(url);
//     if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Could not open link')),
//         );
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(
//           widget.title,
//           style: const TextStyle(color: Colors.white),
//         ),
//         backgroundColor: Colors.deepOrange,
//         leading: const BackButton(color: Colors.white),
//       ),
//       body: _buildBody(),
//     );
//   }

//   Widget _buildBody() {
//     // Show loader only if no data and still loading
//     if (loading && items.isEmpty) {
//       return const Center(
//         child: CircularProgressIndicator(
//           color: Colors.deepOrange,
//           strokeWidth: 3,
//         ),
//       );
//     }
    
//     // Show error only if no cached data
//     if (hasError && items.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.error_outline, size: 60, color: Colors.grey[400]),
//             const SizedBox(height: 16),
//             Text(
//               'Failed to load items',
//               style: TextStyle(fontSize: 16, color: Colors.grey[600]),
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: fetchItems,
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.deepOrange,
//               ),
//               child: const Text('Retry', style: TextStyle(color: Colors.white)),
//             ),
//           ],
//         ),
//       );
//     }
    
//     // Show "no items" only if data loaded successfully but empty
//     if (!loading && items.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               widget.isFullChart ? Icons.table_chart : Icons.play_arrow,
//               size: 64,
//               color: Colors.grey[300],
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'No items available',
//               style: TextStyle(fontSize: 16, color: Colors.grey[600]),
//             ),
//           ],
//         ),
//       );
//     }
    
//     // Show list with pull-to-refresh
//     return RefreshIndicator(
//       onRefresh: fetchItems,
//       color: Colors.deepOrange,
//       child: ListView.builder(
//         padding: const EdgeInsets.all(10),
//         itemCount: items.length,
//         itemBuilder: (ctx, i) {
//           final item = items[i];
//           return Card(
//             margin: const EdgeInsets.only(bottom: 10),
//             elevation: 2,
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: ListTile(
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//                 vertical: 8,
//               ),
//               leading: CircleAvatar(
//                 radius: 24,
//                 backgroundColor: Colors.deepOrange.withOpacity(0.1),
//                 child: Icon(
//                   widget.isFullChart
//                     ? Icons.play_circle_filled
//                     : Icons.play_arrow,
//                   color: widget.isFullChart
//                     ? Colors.red
//                     : Colors.deepOrange,
//                   size: 30,
//                 ),
//               ),
//               title: Text(
//                 item['title'] ?? 'No Title',
//                 style: const TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 16,
//                 ),
//               ),
//               trailing: const Icon(
//                 Icons.arrow_forward_ios,
//                 size: 16,
//                 color: Colors.grey,
//               ),
//               onTap: () => launch(item['link']),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
