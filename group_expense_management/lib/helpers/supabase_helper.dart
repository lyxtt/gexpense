import 'package:supabase_flutter/supabase_flutter.dart';

listenDataChange<T>(
    Map<int, T> maps,
    {required String channel,
    String? schema = "public",
    required String table,
    required T Function(Map<String, dynamic> json) fromJson,
    required int Function(T t) getID,
    Function(T changedItem)? updateRelativeInformation,
    Function()? onNotify}) {
  Supabase.instance.client
      .channel(channel)
      .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: schema,
          table: table,
          callback: (payload) async{
            switch (payload.eventType) {
              case PostgresChangeEvent.insert:
              case PostgresChangeEvent.update:
                {
                  T t = fromJson(payload.newRecord);

                  int id = getID(t);
                  maps[id] = t;
                  if (updateRelativeInformation != null) {
                    await updateRelativeInformation(t);
                  }
                  onNotify?.call();
                  break;
                }
              case PostgresChangeEvent.delete:
                {
                  maps.remove(payload.oldRecord["id"]);
                  onNotify?.call();
                  break;
                }
              default:
                {}
            }
          })
      .subscribe();
}
void listenDataInListChange<T, P>(
    Map<int, P> mapParent, {
      required String channel,
      String schema = "public",
      required String table,
      required T Function(Map<String, dynamic> json) fromJson,
      required int Function(T t) getID,
      required Future<int?> Function(T t) getParentId,
      required List<T> Function(P parent) getListFromParent,
      Function(T changedItem)? updateRelativeInformation,
      Function()? onNotify,
    }) {
  Supabase.instance.client
      .channel(channel)
      .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: schema,
      table: table,
      callback: (payload) async{
        switch (payload.eventType) {
          case PostgresChangeEvent.insert:
          case PostgresChangeEvent.update:
            {
              T newItem = fromJson(payload.newRecord);
              final parentId = await getParentId(newItem);
              P? parent = mapParent[parentId];
              if (parent != null) {
                List<T> list = getListFromParent(parent);
                int index = list.indexWhere((e) => getID(e) == getID(newItem));
                if (index == -1) {
                  list.add(newItem);
                } else {
                  list[index] = newItem;
                }
                if (updateRelativeInformation != null) {
                  await updateRelativeInformation(newItem);
                }
                onNotify?.call();
              }
              break;
            }
          case PostgresChangeEvent.delete:
            {
              print(payload.oldRecord);
              T oldItem = fromJson(payload.oldRecord);
              final parentId = await getParentId(oldItem);
              P? parent = mapParent[parentId];
              if (parent != null) {
                List<T> list = getListFromParent(parent);
                list.removeWhere((e) => getID(e) == getID(oldItem));
                onNotify?.call();
              }
              break;
            }
          default:
            {}
        }
      })
      .subscribe();
}
unsubscribeListenDataChange({required String channel}){
  Supabase.instance.client
      .channel(channel)
      .unsubscribe();
}