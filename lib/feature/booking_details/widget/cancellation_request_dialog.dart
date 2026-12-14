import 'package:flutter/material.dart';
import 'package:demandium_serviceman/feature/booking_details/model/cancellation_request_model.dart';
import 'package:demandium_serviceman/utils/dimensions.dart';
import 'package:demandium_serviceman/utils/styles.dart';

class CancellationRequestDialog extends StatefulWidget {
  final Future<bool> Function(String reason, String? customReason) onSubmit;

  const CancellationRequestDialog({
    super.key,
    required this.onSubmit,
  });

  @override
  State<CancellationRequestDialog> createState() =>
      _CancellationRequestDialogState();
}

class _CancellationRequestDialogState extends State<CancellationRequestDialog> {
  String? _selectedReason;
  final TextEditingController _customReasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  bool get _isOtherSelected => _selectedReason == 'Other';

  Future<void> _handleSubmit() async {
    if (_selectedReason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a cancellation reason.'),
        ),
      );
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);
    final success = await widget.onSubmit(
      _selectedReason!,
      _isOtherSelected ? _customReasonController.text.trim() : null,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.cancel_schedule_send,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    child: Text(
                      'Why do you want to cancel this lead?',
                      style: robotoBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              Text(
                'Your request will be sent to Admin for approval. The lead will not be cancelled immediately.',
                style: robotoRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).hintColor,
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),
              ...CancellationRequestModel.predefinedReasons.map((reason) {
                return RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    reason,
                    style: robotoRegular.copyWith(
                      fontSize: Dimensions.fontSizeDefault,
                    ),
                  ),
                  value: reason,
                  groupValue: _selectedReason,
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          setState(() {
                            _selectedReason = value;
                          });
                        },
                );
              }),
              if (_isOtherSelected) ...[
                const SizedBox(height: Dimensions.paddingSizeSmall),
                TextFormField(
                  controller: _customReasonController,
                  maxLines: 3,
                  enabled: !_isSubmitting,
                  decoration: InputDecoration(
                    labelText: 'Written explanation *',
                    hintText: 'Please explain why you need to cancel this lead...',
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(Dimensions.radiusSmall),
                    ),
                  ),
                  validator: (value) {
                    if (_isOtherSelected &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Please provide a written explanation.';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: Dimensions.paddingSizeDefault),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('Back'),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Submit Request'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
