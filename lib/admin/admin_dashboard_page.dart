import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'admin_controller.dart';
import 'admin_drivers_page.dart';
import 'admin_profile_page.dart';
import 'live_bus_map_page.dart';

class AdminDashboardPage extends GetView<AdminController> {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEAF8EF),
    appBar: AppBar(title: const Text('PlayPlace Admin'), actions: [
      TextButton.icon(onPressed: () => Get.to(() => const AdminProfilePage()),
        icon: const Icon(Icons.account_circle_outlined), label: const Text('My profile')),
      TextButton.icon(onPressed: () => Get.to(() => const AdminDriversPage()),
        icon: const Icon(Icons.groups_outlined), label: const Text('Manage drivers')),
      TextButton.icon(onPressed: () => Get.dialog(const _InviteDialog()),
        icon: const Icon(Icons.person_add_alt_1), label: const Text('Invite admin')),
      IconButton(tooltip: 'Refresh dashboard', onPressed: controller.refreshBuses,
        icon: const Icon(Icons.refresh)),
      IconButton(
        tooltip: 'Sign out',
        onPressed: () => Get.dialog(AlertDialog(
          icon: const Icon(Icons.logout, color: Color(0xFF328B55)),
          title: const Text('Log out of PlayPlace?'),
          content: const Text('Are you sure you want to sign out of your admin account?'),
          actions: [
            TextButton(onPressed: Get.back, child: const Text('Cancel')),
            FilledButton.icon(
              onPressed: () {
                Get.back();
                controller.signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ],
        )),
        icon: const Icon(Icons.logout),
      ),
      const SizedBox(width: 8),
    ]),
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)])),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Fleet overview', style: TextStyle(fontSize: 28,
              fontWeight: FontWeight.w800, color: Color(0xFF17452D))),
            const Text('Register and maintain the buses used by PlayPlace.',
              style: TextStyle(color: Color(0xFF64816D))),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: FilledButton.icon(
              onPressed: () {
                final uid = FirebaseAuth.instance.currentUser?.uid;
                final owned = controller.buses.where((bus) {
                  final data = bus.data();
                  return data['createdBy'] == uid || data['adminUid'] == uid || data['ownerUid'] == uid;
                }).toList();
                Get.to(() => LiveBusMapPage(buses: owned, title: 'My live buses'));
              },
              icon: const Icon(Icons.map_outlined),
              label: const Text('Live bus map'),
            )),
            const SizedBox(height: 12),
            Expanded(child: Obx(() {
              if (controller.isLoading.value && controller.buses.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.error.isNotEmpty && controller.buses.isEmpty) {
                return Center(child: Text(controller.error.value));
              }
              final docs = controller.buses.toList();
              final active = docs.where((d) => d.data()['active'] == true).length;
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (controller.error.isNotEmpty)
                  Text(controller.error.value, style: const TextStyle(color: Colors.red)),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  _Metric(label: 'Registered buses', value: docs.length.toString(),
                    icon: Icons.directions_bus_outlined),
                  _Metric(label: 'Active buses', value: active.toString(),
                    icon: Icons.check_circle_outline),
                ]),
                const SizedBox(height: 12),
                const _PendingDrivers(),
                const SizedBox(height: 12),
                _RecentArrivals(buses: docs),
                const SizedBox(height: 18),
                Row(children: [
                  const Expanded(child: Text('Bus registry',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
                  FilledButton.icon(onPressed: () => Get.dialog(const _BusDialog()),
                    icon: const Icon(Icons.add), label: const Text('Register bus')),
                ]),
                const SizedBox(height: 10),
                Expanded(child: docs.isEmpty
                  ? const Center(child: Text('No buses registered yet. Add your first bus.'))
                  : ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      final data = doc.data();
                      final on = data['active'] == true;
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .78),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3))),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Color(0xFFE1F3E6),
                            child: Icon(Icons.directions_bus, color: Color(0xFF328B55))),
                          title: Text('${data['busNumber'] ?? 'Bus'} · ${data['registrationNumber'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${data['routeName'] ?? 'No route'} • ${data['driverName'] ?? 'No driver assigned'}'),
                          trailing: Wrap(mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: WrapCrossAlignment.center, children: [
                            Chip(label: Text(on ? 'Active' : 'Inactive'),
                              backgroundColor: on ? const Color(0xFFDDF2E3) : const Color(0xFFEEEEEE)),
                            IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined),
                              onPressed: () => Get.dialog(_BusDialog(id: doc.id, data: data))),
                            IconButton(tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => Get.dialog(AlertDialog(
                                title: const Text('Delete this bus?'),
                                content: const Text('This removes the bus record.'),
                                actions: [
                                  TextButton(onPressed: Get.back, child: const Text('Cancel')),
                                  FilledButton(onPressed: () {
                                    Get.back();
                                    controller.deleteBus(doc.id);
                                  }, child: const Text('Delete')),
                                ],
                              ))),
                          ]),
                        ),
                      );
                    },
                  )),
              ]);
            })),
          ]),
        ),
      )),
    ),
  );
}

class _Metric extends StatelessWidget{
 const _Metric({required this.label,required this.value,required this.icon});final String label,value;final IconData icon;
 @override Widget build(BuildContext context)=>Container(width:220,padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.8),borderRadius:BorderRadius.circular(18)),child:Row(children:[Icon(icon,color:const Color(0xFF328B55),size:28),const SizedBox(width:12),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontSize:25,fontWeight:FontWeight.bold)),Text(label,style:const TextStyle(color:Color(0xFF64816D)))])]));
}
class _BusDialog extends StatefulWidget{
 const _BusDialog({this.id,this.data});final String?id;final Map<String,dynamic>?data;
 @override State<_BusDialog>createState()=>_BusDialogState();
}
class _BusDialogState extends State<_BusDialog>{
 late final bus=TextEditingController(text:widget.data?['busNumber']??'');
 late final reg=TextEditingController(text:widget.data?['registrationNumber']??'');
 late final route=TextEditingController(text:widget.data?['routeName']??'');
 late final driver=TextEditingController(text:widget.data?['driverName']??'');
 late final phone=TextEditingController(text:widget.data?['driverPhone']??'');
 bool active=true,saving=false;
 String? driverUid;
 @override void initState(){super.initState();active=widget.data?['active']!=false;driverUid=widget.data?['driverUid']?.toString();}
 @override void dispose(){bus.dispose();reg.dispose();route.dispose();driver.dispose();phone.dispose();super.dispose();}
 Future<void>save()async{
  if(bus.text.trim().isEmpty||reg.text.trim().isEmpty){
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Bus number and registration number are required.')));
   return;
  }
  setState(()=>saving=true);
  try {
   await Get.find<AdminController>().saveBus(id: widget.id, busNumber: bus.text,
    registrationNumber: reg.text, routeName: route.text, driverName: driver.text,
    driverPhone: phone.text, driverUid: driverUid, active: active);
   if (mounted) Navigator.pop(context);
  } catch (e) {
   if (mounted) ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Could not save bus: $e')));
  } finally {
   if (mounted) setState(()=>saving=false);
  }
 }
 @override Widget build(BuildContext context)=>AlertDialog(title:Text(widget.id==null?'Register a bus':'Edit bus'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
  TextField(controller:bus,decoration:const InputDecoration(labelText:'Bus number *')),TextField(controller:reg,decoration:const InputDecoration(labelText:'Registration number *')),
  TextField(controller:route,decoration:const InputDecoration(labelText:'Route / service name')),TextField(controller:driver,decoration:const InputDecoration(labelText:'Driver name')),
  TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Driver phone')),
  Builder(builder: (context) {
   final drivers=Get.find<AdminController>().drivers.where((d)=>d.data()['status']=='approved' && d.data()['active']!=false).toList();
   return DropdownButtonFormField<String>(
    value: drivers.any((d)=>d.id==driverUid)?driverUid:null,
    isExpanded:true,
    decoration:const InputDecoration(labelText:'Primary driver (optional)'),
    items:[const DropdownMenuItem<String>(value:null,child:Text('No driver assigned')),
      for(final d in drivers) DropdownMenuItem(value:d.id,child:Text((d.data()['name']??d.data()['email']??d.id).toString()))],
    onChanged:saving?null:(value)=>setState(()=>driverUid=value),
   );
  }),
  SwitchListTile(value:active,onChanged:(v)=>setState(()=>active=v),title:const Text('Bus is active'))]))),
  actions:[TextButton(onPressed:saving?null:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:saving?null:save,child:Text(saving?'Saving…':'Save'))]);
}
class _InviteDialog extends StatefulWidget{const _InviteDialog();@override State<_InviteDialog>createState()=>_InviteDialogState();}
class _InviteDialogState extends State<_InviteDialog>{
 final email=TextEditingController();bool saving=false;String?error;
 @override void dispose(){email.dispose();super.dispose();}
 Future<void>invite()async{
  final value=email.text.trim().toLowerCase();if(!value.contains('@')){setState(()=>error='Enter a valid email.');return;}setState(()=>saving=true);
  try{
   await Get.find<AdminController>().inviteAdmin(value);
   if(mounted){Navigator.pop(context);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Invitation created. Share the PlayPlace admin page URL with the invited person.')));}
  }on FirebaseException catch(e){if(mounted)setState(()=>error=e.message??'Could not invite admin.');}
  finally{if(mounted)setState(()=>saving=false);}
 }
 @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Invite an administrator'),content:SizedBox(width:380,child:Column(mainAxisSize:MainAxisSize.min,children:[
  const Text('The invited person must register using this exact email. Invitation expires after 7 days.'),
  TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email address')),
  if(error!=null)Text(error!,style:const TextStyle(color:Colors.red))])),
  actions:[TextButton(onPressed:saving?null:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:saving?null:invite,child:Text(saving?'Creating…':'Create invitation'))]);
}
class _PendingDrivers extends StatelessWidget{
 const _PendingDrivers({super.key});
 @override Widget build(BuildContext context){
  final requests=FirebaseFirestore.instance.collection('driverProfiles').where('status',isEqualTo:'pending');
  return FutureBuilder<QuerySnapshot<Map<String,dynamic>>>(future:requests.get(),builder:(context,snapshot){
   if(snapshot.hasError)return Text('Could not load driver requests: ${snapshot.error}');
   if(!snapshot.hasData)return const LinearProgressIndicator();
   final docs=snapshot.data!.docs;
   return Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.72),borderRadius:BorderRadius.circular(18)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     Text('Driver approval requests (${docs.length})',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:17)),
     if(docs.isEmpty)const Padding(padding:EdgeInsets.only(top:8),child:Text('No pending driver requests.')),
     for(final doc in docs)ListTile(contentPadding:EdgeInsets.zero,leading:const CircleAvatar(child:Icon(Icons.person_outline)),
      title:Text((doc.data()['name']??'Driver').toString()),subtitle:Text('${doc.data()['email']??''} · Bus ${doc.data()['busNumber']??''}'),
      trailing:Wrap(mainAxisSize:MainAxisSize.min,children:[
       IconButton(tooltip:'Reject',onPressed:()=>Get.find<AdminController>().reviewDriver(doc, approve: false),icon:const Icon(Icons.close,color:Colors.redAccent)),
       IconButton(tooltip:'Approve',onPressed:()=>Get.find<AdminController>().reviewDriver(doc, approve: true),icon:const Icon(Icons.check_circle,color:Color(0xFF328B55))),
      ]))
    ]));
  });
 }
}

class _RecentArrivals extends StatelessWidget {
 const _RecentArrivals({super.key,required this.buses});
 final List<QueryDocumentSnapshot<Map<String,dynamic>>> buses;
 Future<List<Map<String,dynamic>>> _load() async {
  final items=<Map<String,dynamic>>[];
  for(final bus in buses){
   final snap=await bus.reference.collection('locationStatus').doc('latest').get();
   if(snap.exists){final data=snap.data()!;items.add({...data,'busNumber':bus.data()['busNumber']??'Bus'});}
  }
  items.sort((a,b){
   final at=a['reachedAt'];final bt=b['reachedAt'];
   final ad=at is Timestamp?at.toDate():DateTime.fromMillisecondsSinceEpoch(0);
   final bd=bt is Timestamp?bt.toDate():DateTime.fromMillisecondsSinceEpoch(0);
   return bd.compareTo(ad);
  });
  return items.take(8).toList();
 }
 @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(
  future:_load(),builder:(context,snapshot){
   if(snapshot.hasError)return Text('Could not load arrival updates: ${snapshot.error}');
   if(!snapshot.hasData)return const LinearProgressIndicator();
   final events=snapshot.data!;
   return Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.72),borderRadius:BorderRadius.circular(18)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     const Text('Recent stop arrivals',style:TextStyle(fontWeight:FontWeight.w700,fontSize:17)),
     if(events.isEmpty)const Padding(padding:EdgeInsets.only(top:8),child:Text('No arrival reports yet.')),
     for(final event in events)ListTile(dense:true,contentPadding:EdgeInsets.zero,
      leading:const Icon(Icons.location_on_outlined,color:Color(0xFF328B55)),
      title:Text('${event['busNumber']} · ${event['stopName']??'Stop'}'),
      subtitle:Text('${event['driverName']??'Driver'} · ${event['routeName']??''}'),
      trailing:Text(event['reachedAt'] is Timestamp?TimeOfDay.fromDateTime((event['reachedAt'] as Timestamp).toDate()).format(context):'Just now'),
     )
    ]));
  });
}
