import 'package:flutter_test/flutter_test.dart';

import '../lib/avatar/avatar_catalogue.dart';
import '../lib/avatar/friend_avatar_identity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Only the intended other child selection is rendered', () async {
    final catalogue = await NatterAvatarCatalogue.load();
    final first = catalogue.characters['brim']!.defaultSelection;
    final second = catalogue.characters['miri']!.defaultSelection;
    final view = <String, dynamic>{
      'version': 1,
      'selections': {
        'a': catalogue.encodeSelection(first),
        'b': catalogue.encodeSelection(second),
      },
    };
    Object? lookup(Map<String, dynamic>? data, String viewer, String friend) =>
        friendSelectionFromView(data,
          viewerChildId: viewer, friendChildId: friend);
    expect(catalogue.decodeSelection(lookup(view, 'a', 'b')), second);
    expect(catalogue.decodeSelection(lookup(view, 'b', 'a')), first);
    expect(lookup(view, 'a', 'a'), isNull);
    expect(lookup(view, 'c', 'a'), isNull);
    expect(lookup(view, 'a', 'c'), isNull);
    expect(lookup({...view, 'version': 2}, 'a', 'b'), isNull);
    expect(lookup({...view, 'privateData': 'unexpected'}, 'a', 'b'), isNull);
    expect(lookup({'version': 1, 'selections': {'a': null}}, 'a', 'b'), isNull);
    expect(lookup({'version': 1, 'selections': {'a': null, 'b': null}}, 'a', 'b'), isNull);
    expect(lookup(null, 'a', 'b'), isNull);
  });
}
