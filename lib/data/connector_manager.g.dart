// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'connector_manager.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sharedConnectors)
final sharedConnectorsProvider = SharedConnectorsProvider._();

final class SharedConnectorsProvider
    extends
        $FunctionalProvider<
          SharedPreferences,
          SharedPreferences,
          SharedPreferences
        >
    with $Provider<SharedPreferences> {
  SharedConnectorsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedConnectorsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedConnectorsHash();

  @$internal
  @override
  $ProviderElement<SharedPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharedPreferences create(Ref ref) {
    return sharedConnectors(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPreferences>(value),
    );
  }
}

String _$sharedConnectorsHash() => r'05301ff85bd921f1ad01668256627d5c7dacd19e';

@ProviderFor(ConnectorManager)
final connectorManagerProvider = ConnectorManagerProvider._();

final class ConnectorManagerProvider
    extends $NotifierProvider<ConnectorManager, VocabConnectorManagerData> {
  ConnectorManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'connectorManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$connectorManagerHash();

  @$internal
  @override
  ConnectorManager create() => ConnectorManager();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VocabConnectorManagerData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VocabConnectorManagerData>(value),
    );
  }
}

String _$connectorManagerHash() => r'0c92ab70d00e93f750931f745b61fd96a6da2ec7';

abstract class _$ConnectorManager extends $Notifier<VocabConnectorManagerData> {
  VocabConnectorManagerData build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<VocabConnectorManagerData, VocabConnectorManagerData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VocabConnectorManagerData, VocabConnectorManagerData>,
              VocabConnectorManagerData,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
