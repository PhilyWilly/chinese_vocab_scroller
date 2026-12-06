// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sharedSettings)
final sharedSettingsProvider = SharedSettingsProvider._();

final class SharedSettingsProvider
    extends
        $FunctionalProvider<
          SharedPreferences,
          SharedPreferences,
          SharedPreferences
        >
    with $Provider<SharedPreferences> {
  SharedSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedSettingsHash();

  @$internal
  @override
  $ProviderElement<SharedPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharedPreferences create(Ref ref) {
    return sharedSettings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPreferences>(value),
    );
  }
}

String _$sharedSettingsHash() => r'10f27748f50f4a8f904562084a584d8a5a1e35e6';

@ProviderFor(Settings)
final settingsProvider = SettingsProvider._();

final class SettingsProvider extends $NotifierProvider<Settings, SettingsData> {
  SettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsHash();

  @$internal
  @override
  Settings create() => Settings();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsData>(value),
    );
  }
}

String _$settingsHash() => r'b06c1d3f3a2561ab339b72da3619a3ccec695200';

abstract class _$Settings extends $Notifier<SettingsData> {
  SettingsData build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SettingsData, SettingsData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SettingsData, SettingsData>,
              SettingsData,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
