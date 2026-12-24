import 'dart:convert';

import 'package:meta/meta.dart';

import '../../youtube_explode_dart.dart';
import '../reverse_engineering/pages/watch_page.dart';
import '../reverse_engineering/player/player_response.dart';

@internal
class VideoController {
  static const Map<String, String> _clientNameIds = {
    'WEB': '1',
    'MWEB': '2',
    'ANDROID': '3',
    'IOS': '5',
    'TVHTML5': '7',
    'WEB_EMBEDDED_PLAYER': '56',
    'MEDIA_CONNECT_FRONTEND': '86',
    'VISIONOS': '101',
  };

  @protected
  final YoutubeHttpClient httpClient;

  VideoController(this.httpClient);

  Future<PlayerResponse> getPlayerResponse(
      VideoId videoId, YoutubeApiClient client,
      {WatchPage? watchPage}) async {
    final payload = client.payload;
    assert(payload['context'] != null, 'client must contain a context');
    assert(payload['context']!['client'] != null,
        'client must contain a context.client');

    final rawContext = payload['context'] as Map<String, dynamic>;
    final rawClient = rawContext['client'] as Map<String, dynamic>;
    final clientContext = Map<String, dynamic>.from(rawClient);
    final context = <String, dynamic>{
      ...rawContext,
      'client': clientContext,
    };

    final userAgent = clientContext['userAgent'] as String?;
    final ytCfg = watchPage?.ytCfg;

    final body = <String, dynamic>{
      ...payload,
      'context': context,
      'videoId': videoId.value,
      if (ytCfg?.containsKey('STS') ?? false)
        'playbackContext': {
          'contentPlaybackContext': {
            'html5Preference': 'HTML5_PREF_WANTS',
            'signatureTimestamp': ytCfg!['STS'].toString()
          }
        }
    };
    if (clientContext['clientName'] == 'IOS') {
      clientContext['visitorData'] =
          await _extractVisitorData(httpClient, client);
    }

    final clientName = clientContext['clientName']?.toString();
    final clientId = clientName == null
        ? null
        : _clientNameIds[clientName.trim().toUpperCase()];

    final content = await httpClient.postString(
      client.apiUrl,
      body: body,
      headers: {
        if (userAgent != null) 'User-Agent': userAgent,
        if (clientId != null) 'X-Youtube-Client-Name': clientId,
        'X-Youtube-Client-Version': clientContext['clientVersion'],
        if (ytCfg != null)
          'X-Goog-Visitor-Id': ytCfg['INNERTUBE_CONTEXT']['client']
              ['visitorData'],
        'Origin': 'https://www.youtube.com',
        'Sec-Fetch-Mode': 'navigate',
        'Content-Type': 'application/json',
        if (watchPage != null) 'Cookie': watchPage.cookieString,
        ...client.headers,
      },
    );
    return PlayerResponse.parse(content);
  }

  String? _visitorData;

  Future<String> _extractVisitorData(
      YoutubeHttpClient http, YoutubeApiClient client) async {
    if (_visitorData != null) {
      return _visitorData!;
    }

    var response =
        await http.getString('https://www.youtube.com/sw.js_data', headers: {
      'User-Agent': client.payload['context']['client']['userAgent']!,
      'Content-Type': 'application/json',
    });

    if (response.startsWith(")]}'")) {
      response = response.substring(4);
    }

    final data = json.decode(response) as List<dynamic>;
    final value = data[0][2][0][0][13];

    return _visitorData = value;
  }
}
