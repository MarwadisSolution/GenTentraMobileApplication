import 'package:flutter/material.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/StateProfile/Tabs/UrbanCreators/urban_creator_model.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/reusable_functions.dart';

class UrbanCreatorCard extends StatefulWidget {
  const UrbanCreatorCard({super.key, required this.creator});

  final UrbanCreator creator;

  @override
  State<UrbanCreatorCard> createState() => _UrbanCreatorCardState();
}

class _UrbanCreatorCardState extends State<UrbanCreatorCard> {
  int imageIndex = 0;

  @override
  void didUpdateWidget(covariant UrbanCreatorCard oldWidget) {
    // TODO: implement didUpdateWidget
    super.didUpdateWidget(oldWidget);
    if (oldWidget.creator != widget.creator) {
      imageIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;

    final double h = MediaQuery.of(context).size.height;
    final double w = MediaQuery.of(context).size.width;
    return Container(
        margin: EdgeInsets.only(
          bottom: h * 0.02, // Space between cards
        ),
      height: h*0.7,
      decoration: BoxDecoration(
        color: ColorScheme.of(context).surface,
        borderRadius: BorderRadius.circular(w*0.07),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
              child: PageView.builder(
                  itemCount: creator.images.isEmpty?1:creator.images.length,
                  onPageChanged: (i){
                    setState(()=>imageIndex=i);
                  },
                itemBuilder: (context, i){
                    if(creator.images.isEmpty){
                      return creator.logo.isNotEmpty?buildImageWidget(creator.logo)
                          : const SizedBox.shrink();
                    }
                    return buildImageWidget(creator.images[i]);
                },
              ),
          ),
          if(creator.logo.isNotEmpty && creator.images.isNotEmpty)
            Positioned(
                top: w*0.06,
                left: w*0.06,
                child:Container(
                  height: h*0.07,
                  width: h*0.07,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(w*0.03),
                    color: ColorScheme.of(context).surface
                  ),
                  child: Padding(
                    padding:  EdgeInsets.all(w*0.017),
                    child: buildImageWidget(
                        height: h*0.05, width: h*0.05,
                        creator.logo
                    ),
                  ),
                )
            ),
          if(creator.images.length>1)
           Positioned(
               right: w*0.04,
               bottom: h*0.22,
               child:Wrap(
                 spacing: 10,
                 children: [
                   for (var i = 0; i < creator.images.length; i++)
                                       Container(
                                         width: w*0.025,
                                         height: w*0.025,
                                         decoration: BoxDecoration(
                                           shape: BoxShape.circle,
                                           color: i == imageIndex
                                               ? const Color(0xfffe3a31)
                                               : Colors.transparent,
                                           border: Border.all(color: ColorScheme.of(context).onSurface.withOpacity(0.13)),
                                         ),
                                       ),
                 ],
               )
           ),
Positioned(
    bottom: 0,
    left: 0,
    right: 0,
    child: Container(
      height: h*0.2,
    padding: EdgeInsets.only(left: w*0.07
    ),
      decoration:  BoxDecoration(
      color: ColorScheme.of(context).surface,
      borderRadius: BorderRadius.circular(
          w*0.07
      ),
    ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          creator.images.isEmpty && creator.logo.isNotEmpty
              ? buildImageWidget(
                  creator.logo,
                  height: h * 0.006,
                )
              : SizedBox.shrink(),

          if (creator.name.isNotEmpty)
            Container(
              padding: EdgeInsets.only(
                top: w * 0.015,
                bottom: w * 0.015,
                left: w * 0.03,
                right: w * 0.03,
              ),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
              ),
              child: Text(
                creator.name,
                style: TextStyle(
                  fontSize: w*0.04,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: Color(0xFFD9B883),
                ),
              ),
            ),
                          LayoutBuilder(builder: (_, constraints)=>
                              Wrap(
                                runSpacing: h*0.01,
                                spacing: w*0.08,
                                children: [
                                  for (final stat in creator.statistics.entries)
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stat.value,
                                        style: TextStyle(
                                          fontSize: w*0.05,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        ),
                                        Text(
                                          stat.key,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w400,
                                            fontSize: w*0.04,
                                            letterSpacing: 0.21,
                                            color: ColorScheme.of(context).onSurface.withOpacity(0.7),
                                          ),
                                        )
                                      ],
                                    )

                                ],
                              )
                                        ),

        ],
      ),
    )
    )
    ]
      )
    );
    // return SizedBox(
    //   height: h * 0.5,
    //   child: PageView.builder(
    //     itemCount: creator.images.length,
    //     onPageChanged: (i) => setState(() => imageIndex = i),
    //     itemBuilder: (_, i) {
    //       return Stack(
    //         children: [
    //           Positioned.fill(child: buildImageWidget(creator.images[i])),
    //           if (creator.images.length > 1)
    //             Positioned(
    //               right: 20,
    //               bottom: 70,
    //               left: 20,
    //               child: Wrap(
    //                 alignment: WrapAlignment.end,
    //                 spacing: 10,
    //                 runSpacing: 10,
    //                 children: [
    //                   for (var i = 0; i < creator.images.length; i++)
    //                     Container(
    //                       width: 10,
    //                       height: 10,
    //                       decoration: BoxDecoration(
    //                         shape: BoxShape.circle,
    //                         color: i == imageIndex
    //                             ? const Color(0xfffe3a31)
    //                             : Colors.black38,
    //                         border: Border.all(color: Colors.white70),
    //                       ),
    //                     ),
    //                 ],
    //               ),
    //             ),
    //           Positioned(
    //             bottom: 20,
    //             child: Container(
    //               width: w - 32,
    //               decoration: BoxDecoration(
    //                 color: Colors.white,
    //                 borderRadius: BorderRadius.only(
    //                   topLeft: Radius.circular(20),
    //                   topRight: Radius.circular(20),
    //                 ),
    //               ),
    //               child: Padding(
    //                 padding: EdgeInsets.only(left: w * 0.05,right: w*0.05),
    //                 child: Column(
    //                   crossAxisAlignment: CrossAxisAlignment.start,
    //                   children: [
    //                     creator.images.isEmpty && creator.logo.isNotEmpty
    //                         ? buildImageWidget(
    //                             creator.logo,
    //                             height: h * 0.006,
    //                           )
    //                         : SizedBox.shrink(),
    //
    //                     if (creator.name.isNotEmpty)
    //                       Container(
    //                         padding: EdgeInsets.only(
    //                           top: w * 0.015,
    //                           bottom: w * 0.015,
    //                           left: w * 0.03,
    //                           right: w * 0.03,
    //                         ),
    //                         // padding: EdgeInsets.symmetric(
    //                         //   horizontal: 20,
    //                         //   vertical: 40 / 2,
    //                         // ),
    //                         decoration: BoxDecoration(
    //                           color: Colors.black,
    //                           borderRadius: BorderRadius.vertical(
    //                             bottom: Radius.circular(10),
    //                           ),
    //                         ),
    //                         child: Text(
    //                           creator.name,
    //                           style: TextStyle(
    //                             fontSize: w*0.04,
    //                             fontWeight: FontWeight.w600,
    //                             letterSpacing: 0.2,
    //                             color: Color(0xFFD9B883),
    //                           ),
    //                         ),
    //                       ),
    //                      SizedBox(height: h*0.01,),
    //                 LayoutBuilder(builder: (_, constraints)=>
    //                     Wrap(
    //                       runSpacing: h*0.01,
    //                       spacing: w*0.08,
    //                       children: [
    //                         for (final stat in creator.statistics.entries)
    //                           Column(
    //                             crossAxisAlignment: CrossAxisAlignment.start,
    //                             children: [
    //                               Text(
    //                                 stat.value,
    //                               style: TextStyle(
    //                                 fontSize: w*0.05,
    //                                 fontWeight: FontWeight.w700,
    //                               ),
    //                               ),
    //                               Text(
    //                                 stat.key,
    //                                 style: TextStyle(
    //                                   fontWeight: FontWeight.w400,
    //                                   fontSize: w*0.04,
    //                                   letterSpacing: 0.21,
    //                                   color: ColorScheme.of(context).onSurface.withOpacity(0.7),
    //                                 ),
    //                               )
    //                             ],
    //                           )
    //
    //                       ],
    //                     )
    //                 )
    //                   ],
    //                 ),
    //               ),
    //             ),
    //           ),
    //         ],
    //       );
    //     },
    //   ),
    // );
  }
}

// import 'urban_creator_model.dart';
//
// class UrbanCreatorCard extends StatefulWidget {
//   const UrbanCreatorCard({super.key, required this.creator});
//   final UrbanCreator creator;
//
//   @override
//   State<UrbanCreatorCard> createState() => _UrbanCreatorCardState();
// }
//
// class _UrbanCreatorCardState extends State<UrbanCreatorCard> {
//   int imageIndex = 0;
//
//   @override
//   Widget build(BuildContext context) {
//     final creator = widget.creator;
//     final theme = Theme.of(context).textTheme;
//     final inset = theme.bodyLarge!.fontSize!;
//     return Card(
//       color: Colors.red,
//       elevation: 0.5,
//       margin: EdgeInsets.only(bottom: inset / 2),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(inset)),
//       clipBehavior: Clip.antiAlias,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           if (creator.images.isNotEmpty)
//             AspectRatio(
//               aspectRatio: 1.12,
//               child: Stack(
//                 fit: StackFit.expand,
//                 children: [
//                   PageView.builder(
//                     itemCount: creator.images.length,
//                     onPageChanged: (i) => setState(() => imageIndex = i),
//                     itemBuilder: (_, i) => Image.network(
//                       creator.images[i],
//                       fit: BoxFit.fill,
//                       errorBuilder: (_, _, _) => const Center(
//                         child: Icon(Icons.image),
//                       ),
//                     ),
//                   ),
//                   if (creator.logo.isNotEmpty)
//                     Positioned(
//                       top: inset,
//                       left: inset,
//                       child: ClipRRect(
//                         borderRadius: BorderRadius.circular(inset / 2),
//                         child: Image.network(
//                           creator.logo,
//                           width: inset * 3,
//                           height: inset * 3,
//                           fit: BoxFit.fill,
//                           errorBuilder: (_, _, _) => const SizedBox.shrink(),
//                         ),
//                       ),
//                     ),
//                   if (creator.images.length > 1)
//                     Positioned(
//                       right: inset,
//                       bottom: inset,
//                       left: inset,
//                       child: Wrap(
//                         alignment: WrapAlignment.end,
//                         spacing: inset / 4,
//                         runSpacing: inset / 4,
//                         children: [
//                           for (var i = 0; i < creator.images.length; i++)
//                             Container(
//                               width: inset / 2,
//                               height: inset / 2,
//                               decoration: BoxDecoration(
//                                 shape: BoxShape.circle,
//                                 color: i == imageIndex
//                                     ? const Color(0xfffe3a31)
//                                     : Colors.black38,
//                                 border: Border.all(color: Colors.white70),
//                               ),
//                             ),
//                         ],
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//              Padding(
//               padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   if (creator.images.isEmpty && creator.logo.isNotEmpty)
//                     Image.network(
//                       creator.logo,
//                       height: inset * 3,
//                       fit: BoxFit.contain,
//                       errorBuilder: (_, _, _) => const SizedBox.shrink(),
//                     ),
//                   if (creator.name.isNotEmpty)
//                     Container(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: inset,
//                         vertical: inset / 2,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.black,
//                         borderRadius: BorderRadius.vertical(
//                           bottom: Radius.circular(inset),
//                         ),
//                       ),
//                       child: Text(
//                         creator.name,
//                         style: theme.titleSmall?.copyWith(color: Colors.white),
//                       ),
//                     ),
//                   LayoutBuilder(
//                     builder: (_, constraints) => Wrap(
//                       runSpacing: inset / 2,
//                       children: [
//                         for (final stat in creator.statistics.entries)
//                           SizedBox(
//                             width: constraints.maxWidth / 2,
//                             child: Padding(
//                               padding: EdgeInsets.only(
//                                 top: inset / 2,
//                                 right: inset / 2,
//                               ),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     stat.value,
//                                     style: theme.titleSmall?.copyWith(
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                   ),
//                                   Text(stat.key, style: theme.bodySmall),
//                                 ],
//                               ),
//                             ),
//                           ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//
//         ],
//       ),
//     );
//   }
// }
