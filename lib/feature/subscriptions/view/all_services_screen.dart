import 'package:demandium_serviceman/feature/service_details/controller/service_category_controller.dart';
import 'package:demandium_serviceman/feature/service_details/model/category_model.dart';
import 'package:demandium_serviceman/feature/subscriptions/widget/subcategory/category_item_widget.dart';
import 'package:demandium_serviceman/feature/subscriptions/widget/subcategory/no_subscription_widget.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

class AllServicesScreen extends StatefulWidget {
  const AllServicesScreen({super.key});

  @override
  State<AllServicesScreen> createState() => _AllServicesScreenState();
}

class _AllServicesScreenState extends State<AllServicesScreen> {
  AutoScrollController? subscriptionMenuController;

  @override
  void initState() {
    super.initState();
    ServiceCategoryController controller = Get.find();
    subscriptionMenuController = AutoScrollController(
      viewportBoundaryGetter: () =>
          Rect.fromLTRB(0, 0, 0, MediaQuery.of(context).padding.bottom),
      axis: Axis.vertical,
    );
    controller.getCategoryList(reloadSubcategory: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      appBar: CustomAppBar(title: "all_services".tr),
      body: GetBuilder<ServiceCategoryController>(
        builder: (serviceCategoryController) {
          if (serviceCategoryController.serviceCategoryList == null) {
            return Center(child: CircularProgressIndicator());
          }

          List<ServiceCategoryModel> serviceCategoryList = [];
          serviceCategoryList.add(
            ServiceCategoryModel(name: 'all'.tr, id: "all"),
          );
          serviceCategoryList.addAll(
            serviceCategoryController.serviceCategoryList ?? [],
          );

          return Column(
            children: [
              Container(
                color: Theme.of(context).cardColor,
                width: double.infinity,
                height: 50,
                padding: const EdgeInsets.symmetric(
                  vertical: Dimensions.paddingSizeSmall,
                  horizontal: Dimensions.paddingSizeSmall,
                ),
                child: ListView.builder(
                  controller: subscriptionMenuController,
                  itemCount: serviceCategoryList.length,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  itemBuilder: (context, index) {
                    return AutoScrollTag(
                      controller: subscriptionMenuController!,
                      key: ValueKey(index),
                      index: index,
                      child: CategoryItemWidget(
                        categoryName: serviceCategoryList[index].name ?? '',
                        isSelected:
                            serviceCategoryController.selectedCategory == index,
                        onTap: () async {
                          serviceCategoryController.changeCategory(index);
                          serviceCategoryController.getSubCategoryList(
                            offset: 1,
                            isFromPagination: false,
                            categoryId:serviceCategoryList[index].id
                          );

                          await subscriptionMenuController!.scrollToIndex(
                            index,
                            preferPosition: AutoScrollPosition.middle,
                            duration: const Duration(milliseconds: 1000),
                          );
                          await subscriptionMenuController!.highlight(index);
                        },
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: serviceCategoryController.isSubCategoryLoading
                    ? Center(child: CircularProgressIndicator())
                    : serviceCategoryController.serviceSubCategoryList.isEmpty
                    ? NoSubscriptionWidget(fromAll: true)
                    : ListView.builder(
                        padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                        itemCount: serviceCategoryController
                            .serviceSubCategoryList
                            .length,
                        itemBuilder: (context, index) {
                          var service = serviceCategoryController
                              .serviceSubCategoryList[index];
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: Dimensions.paddingSizeDefault,
                            ),
                            child: Container(
                              padding: EdgeInsets.all(
                                Dimensions.paddingSizeSmall,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(
                                  Dimensions.radiusDefault,
                                ),
                                boxShadow: Get.isDarkMode
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Colors.grey[200]!,
                                          blurRadius: 5,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                border: Border.all(
                                  color: Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.1),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      Dimensions.radiusSmall,
                                    ),
                                    child: CustomImage(
                                      image: service.imageFullPath ?? "",
                                      height: 70,
                                      width: 70,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  SizedBox(width: Dimensions.paddingSizeSmall),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          service.name ?? "",
                                          style: robotoMedium.copyWith(
                                            fontSize: Dimensions.fontSizeLarge,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(
                                          height:
                                              Dimensions.paddingSizeExtraSmall,
                                        ),
                                        Text(
                                          service.description ?? "",
                                          style: robotoRegular.copyWith(
                                            fontSize: Dimensions.fontSizeSmall,
                                            color: Theme.of(
                                              context,
                                            ).textTheme.bodySmall!.color,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(
                                          height: Dimensions.paddingSizeSmall,
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            InkWell(
                                              onTap: () {
                                                serviceCategoryController
                                                    .changeSubscriptionStatus(
                                                      service.id!,
                                                      index,
                                                      fromPage: "category",
                                                    );
                                              },
                                              child: Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: Dimensions
                                                      .paddingSizeDefault,
                                                  vertical: Dimensions
                                                      .paddingSizeExtraSmall,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      service.isSubscribed == 1
                                                      ? Theme.of(context)
                                                            .colorScheme
                                                            .error
                                                            .withOpacity(0.1)
                                                      : Theme.of(context)
                                                            .primaryColor
                                                            .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        Dimensions.radiusLarge,
                                                      ),
                                                  border: Border.all(
                                                    color:
                                                        service.isSubscribed ==
                                                            1
                                                        ? Theme.of(
                                                            context,
                                                          ).colorScheme.error
                                                        : Theme.of(
                                                            context,
                                                          ).primaryColor,
                                                  ),
                                                ),
                                                child:
                                                    serviceCategoryController
                                                            .isSubscriptionLoading &&
                                                        serviceCategoryController
                                                                .selectedSubscriptionIndex ==
                                                            index
                                                    ? SizedBox(
                                                        height: 15,
                                                        width: 15,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                            ),
                                                      )
                                                    : Text(
                                                        service.isSubscribed ==
                                                                1
                                                            ? "unsubscribe".tr
                                                            : "subscribe".tr,
                                                        style: robotoMedium.copyWith(
                                                          color:
                                                              service.isSubscribed ==
                                                                  1
                                                              ? Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .error
                                                              : Theme.of(
                                                                  context,
                                                                ).primaryColor,
                                                          fontSize: Dimensions
                                                              .fontSizeSmall,
                                                        ),
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
