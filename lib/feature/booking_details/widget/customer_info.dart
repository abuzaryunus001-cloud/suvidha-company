
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class BookingDetailsCustomerInfo extends StatelessWidget {
  final BookingDetailsContent bookingDetails;

  const BookingDetailsCustomerInfo({
    super.key,
    required this.bookingDetails,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BookingDetailsController>(
      builder: (bookingDetailsController) {
        final addr = bookingDetails.serviceAddress ??
            bookingDetails.subBooking?.serviceAddress;

        final customerPhone =
            addr?.contactPersonNumber ??
                bookingDetails.customer?.phone ??
                bookingDetails.subBooking?.customer?.phone ??
                '';

        final canShowContact =
            bookingDetails.bookingStatus == 'accepted' ||
                bookingDetails.bookingStatus == 'ongoing' ||
                bookingDetails.bookingStatus == 'completed';

        final displayPhone = canShowContact
            ? (customerPhone.isNotEmpty
            ? customerPhone
            : bookingDetails.customer?.email ?? '')
            : '******';

        String whatsappNumber(String number) {
          String digits = number.replaceAll(RegExp(r'[^0-9]'), '');

          if (digits.startsWith('0')) {
            digits = digits.substring(1);
          }

          if (digits.length == 10) {
            digits = '91$digits';
          }

          return digits;
        }

        Future<void> callCustomer() async {
          final uri = Uri(scheme: 'tel', path: customerPhone);
          await launchUrl(uri);
        }

        Future<void> whatsappCustomer() async {
          final number = whatsappNumber(customerPhone);
          if (number.isEmpty) return;

          final uri = Uri.parse('https://wa.me/$number');
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withValues(alpha: 0.5),
            boxShadow: Get.find<ThemeController>().darkTheme
                ? null
                : lightShadow,
          ),
          margin: const EdgeInsets.symmetric(
            vertical: Dimensions.paddingSizeSmall,
          ),
          padding: const EdgeInsets.symmetric(
            vertical: Dimensions.paddingSizeDefault,
            horizontal: Dimensions.paddingSizeDefault,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'customer_info'.tr,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context).primaryColorLight,
                ),
              ),

              const SizedBox(height: Dimensions.paddingSizeDefault),

              BottomCard(
                name: addr?.contactPersonName ??
                    '${bookingDetails.customer?.firstName ?? ''} '
                        '${bookingDetails.customer?.lastName ?? ''}',
                phone: displayPhone,
                image: bookingDetails.customer?.profileImageFullPath ??
                    bookingDetails.subBooking?.customer?.profileImageFullPath ??
                    '',
                address: () {
                  if (addr == null) return 'address_not_found'.tr;

                  String full = addr.address ?? '';

                  if (addr.house != null && addr.house!.isNotEmpty) {
                    full += ', Flat/House No: ${addr.house}';
                  }

                  if (addr.floor != null && addr.floor!.isNotEmpty) {
                    full += ', Floor: ${addr.floor}';
                  }

                  if (addr.road != null && addr.road!.isNotEmpty) {
                    full += ', Road/Gali: ${addr.road}';
                  }

                  return full.isNotEmpty
                      ? full
                      : 'address_not_found'.tr;
                }(),
              ),

              if (canShowContact && customerPhone.isNotEmpty) ...[
                const SizedBox(height: Dimensions.paddingSizeDefault),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: callCustomer,
                        icon: const Icon(Icons.call, size: 18),
                        label: const Text('Call Customer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: whatsappCustomer,
                        icon: const Icon(Icons.chat, size: 18),
                        label: const Text('WhatsApp'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
