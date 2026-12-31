import 'package:flutter/material.dart';

import 'utils/collection_client.dart';
import 'utils/protocol_settings.dart';

class CollectionSettingsPage extends StatefulWidget {
  const CollectionSettingsPage({super.key});

  @override
  State<CollectionSettingsPage> createState() => _CollectionSettingsPageState();
}

class _CollectionSettingsPageState extends State<CollectionSettingsPage> {
  final _addressController = TextEditingController();
  final _distanceController = TextEditingController();
  final _client = CollectionClient();
  final _protocolSettings = ProtocolSettingsRepository();
  bool _isLoading = true;
  bool _isTesting = false;
  bool _isSaving = false;
  bool _isSavingDistance = false;
  String? _message;
  String? _distanceMessage;
  String? _distanceError;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _distanceController.dispose();
    _client.close();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final address = await _client.getServerAddress();
      final distance = await _protocolSettings.loadDistanceBetweenMarksCm();
      if (!mounted) return;
      _addressController.text = address ?? '';
      _distanceController.text =
          distance == null ? '' : _formatDistance(distance);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        "Les réglages enregistrés n'ont pas pu être chargés : $error",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _message = null;
    });
    try {
      await _client.testConnection(_addressController.text);
      if (mounted) _showMessage('Connexion réussie.');
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is CollectionClientException
              ? error.message
              : 'Connexion impossible. Vérifiez le réseau et l’adresse du serveur.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Future<void> _saveAddress() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _client.saveServerAddress(_addressController.text);
      if (mounted) {
        _showMessage(
          _addressController.text.trim().isEmpty
              ? 'Adresse supprimée. Aucun résultat ne sera envoyé.'
              : 'Adresse du serveur enregistrée.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is CollectionClientException
              ? error.message
              : "L'adresse du serveur n'a pas pu être enregistrée.",
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveDistance() async {
    final error = validateMarkDistanceInput(_distanceController.text);
    if (error != null) {
      setState(() {
        _distanceError = error;
        _distanceMessage = null;
      });
      return;
    }

    final distance = parseMarkDistanceInput(_distanceController.text);
    if (distance == null) {
      setState(() {
        _distanceError = 'Saisissez une distance valide.';
        _distanceMessage = null;
      });
      return;
    }

    setState(() {
      _isSavingDistance = true;
      _distanceError = null;
      _distanceMessage = null;
    });
    try {
      await _protocolSettings.saveDistanceBetweenMarksCm(distance);
      if (mounted) {
        setState(() {
          _distanceController.text = _formatDistance(distance);
          _distanceMessage = 'Distance entre les marques enregistrée.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _distanceMessage = 'La distance n’a pas pu être enregistrée : $error';
        });
      }
    } finally {
      if (mounted) setState(() => _isSavingDistance = false);
    }
  }

  String _formatDistance(double distance) =>
      distance == distance.roundToDouble()
          ? distance.toInt().toString()
          : distance.toString().replaceAll('.', ',');

  void _showMessage(String message, {bool isError = false}) {
    setState(() {
      _message = message;
      _messageIsError = isError;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Réglages de collecte'),
        backgroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Adresse du serveur de collecte',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Saisissez l’adresse du PC sur le réseau local, '
                          'par exemple http://192.168.1.20:5000.',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          key: const Key('collection_server_address'),
                          controller: _addressController,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: const InputDecoration(
                            labelText: 'Adresse du serveur',
                            hintText: 'http://192.168.1.20:5000',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('collection_test_connection'),
                              onPressed: _isTesting ? null : _testConnection,
                              icon: _isTesting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.wifi_tethering),
                              label: const Text('Tester la connexion'),
                            ),
                            ElevatedButton.icon(
                              key: const Key('collection_save_address'),
                              onPressed: _isSaving ? null : _saveAddress,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Enregistrer'),
                            ),
                          ],
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _message!,
                            key: const Key('collection_settings_message'),
                            style: TextStyle(
                              color: _messageIsError
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const Divider(height: 36),
                        const Text(
                          'Distance entre les marques',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Distance au sol entre la marque des pieds du patient '
                          'et celle du téléphone. La valeur est conservée avec '
                          'chaque séance. Bornes de saisie : 50 à 1000 cm.',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          key: const Key('mark_distance_input'),
                          controller: _distanceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Distance entre les marques (cm)',
                            border: const OutlineInputBorder(),
                            errorText: _distanceError,
                          ),
                          onChanged: (_) {
                            if (_distanceError != null) {
                              setState(() => _distanceError =
                                  validateMarkDistanceInput(
                                      _distanceController.text));
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ElevatedButton.icon(
                            key: const Key('mark_distance_save'),
                            onPressed: _isSavingDistance || _isLoading
                                ? null
                                : _saveDistance,
                            icon: _isSavingDistance
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: const Text('Enregistrer la distance'),
                          ),
                        ),
                        if (_distanceMessage != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _distanceMessage!,
                            key: const Key('mark_distance_message'),
                            style: TextStyle(
                              color: _distanceMessage!
                                      .startsWith('La distance n’a pas')
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
