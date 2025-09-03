import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/dbHelper.dart';
import 'package:sqflite/sqflite.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class LoadView extends StatefulWidget {
  const LoadView({super.key});

  @override
  State<LoadView> createState() => _LoadViewState();
}
  
class _LoadViewState extends State<LoadView> {
  List<Map<String, dynamic>> dataResults = [];
  bool loading = false;
  double latitude = 0;
  double longitude = 0;
  bool watchActive = false;

  StreamSubscription<Position>? positionStream;

  @override
  void initState() {
    super.initState();
    _createTable();
    getData();
  }



  Future<void> stopGps() async {
    positionStream?.cancel();
    positionStream = null;

    setState(() {
      latitude = 0;
      longitude = 0;
      watchActive = false;
    });
  }

  void getPosition() async {
    LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );

    positionStream = Geolocator.getPositionStream(locationSettings: locationSettings)
      .listen((Position position) {
        print("latitude: ${position.latitude}, longitude: ${position.longitude}");
        setState(() {
          latitude = position.latitude;
          longitude = position.longitude;
          watchActive = true;
        });
      }
    );
  }
  
  Future<void> onGps() async {
    var status = await Permission.location.status;

    if (!status.isGranted) {
      var result = await Permission.location.request();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Permissão: ${result.isGranted ? 'Concedida': 'Negada'}")),
      );
      
    }
    else {
      setState(() {
        watchActive = true;
      });

      getPosition();
    }
  }

  Future<void> getData() async {
    try {

      Database db = await DBHelper.getDBConnection();

      final allData = await DBHelper.getItems(db, "data");

      setState(() {
        dataResults = allData;
      });
    }
    catch(err) {
      print("Erro em getData: $err");
    }
  }

  Future<void> _createTable() async {
    final db = await DBHelper.getDBConnection();
    await DBHelper.createTable(
      db,
      "data",
      "id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, sprite TEXT, official_artwork TEXT, base_experience INTEGER"
    );
  }

  Future<void> resetData() async {
    final db = await DBHelper.getDBConnection();
    DBHelper.deleteItems(db, "data");

    setState(() {
      dataResults = [];
    });

    setState(() {
      loading = false;
    });

    getData();
  }


  Future<void> loadData() async {
    try {

      setState(() {
        loading = true;
      });

      Database db = await DBHelper.getDBConnection();

      int i = 0;
      String? next;
      String urlApi = "";

      while(i < 60) {
        if (next != null && next != "") {
          urlApi = next;
        }
        else {
          urlApi = "https://pokeapi.co/api/v2/pokemon";
        }

        final response = await http.get(Uri.parse(urlApi));

        if (response.statusCode == 200) {
          final responseData = json.decode(response.body);

          next = responseData["next"];

          final results = responseData["results"] as List<dynamic>;

          final futures = results.map((item) async {
            try {
              final res = await http.get(Uri.parse(item["url"]));
              if (res.statusCode == 200) {
                final resData = json.decode(res.body);  

                if (resData["id"] != null) {
                  await DBHelper.insertItem(
                    db, 
                    "data", 
                    [
                      resData["id"],
                      resData["name"],
                      resData["sprites"]?["front_default"],
                      resData["sprites"]?["other"]?["official-artwork"]?["front_default"] ?? "",
                      resData["base_experience"] ?? 0,
                    ],
                    "?,?,?,?,?"
                  );
                }
              }
            }
            catch(err) {
              print("Erro interno em loadData: $err");
            }
          });  
          
          await Future.wait(futures);
                  
        }
        i++;
      }

      setState(() {
        loading = false;
      });

      getData();

      print("Dados inseridos");

    }
    catch(err) {
      print("Erro em loadData: $err");
    }
  }

  Widget renderItem(Map<String, dynamic> item, double width, double height) {
    return Container(
      width: width * 0.90,
      height: height * 0.17,
      margin: EdgeInsets.only(top: height * 0.02),
      padding: EdgeInsets.all(width * 0.035),
      decoration: BoxDecoration(
        color: const Color(0xFFD5D5D5),
        borderRadius: BorderRadius.circular(width * 0.02),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Textos
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${item['id']} - ${item['name']}",
                style: TextStyle(
                  color: const Color(0xFF252525),
                  fontSize: width * 0.07,
                ),
              ),
              Text(
                "Experiência base: ${item['base_experience']}",
                style: TextStyle(
                  color: const Color(0xFF454545),
                  fontSize: width * 0.042,
                ),
              ),
            ],
          ),

          Image.network(
            item['official_artwork'],
            width: width * 0.25,
            height: height * 0.13,
            fit: BoxFit.cover,
          ),
        ],
      ),
    );
  }
    
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: width,
            height: height * 0.4,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                if (watchActive == true) ...[
                  SizedBox(
                    width: width * 0.7,
                    height: height * 0.08,
                    child: TextField(
                      controller: TextEditingController(
                          text: '$latitude, $longitude'), // mostra coordenadas
                      enabled: false, // campo não editável
                      decoration: InputDecoration(
                        labelText: 'Coordenadas',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFF0048FF)),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  SizedBox(
                    width: width * 0.53,
                    height: height * 0.075,
                    child: ElevatedButton(
                      onPressed: stopGps,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:Colors.blue,
                        side: BorderSide(
                          color:Colors.blue,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        'Desligar GPS',
                        style: TextStyle(fontSize: width * 0.047, color: Colors.white),
                      ),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: width * 0.53,
                    height: height * 0.075,
                    child: ElevatedButton(
                      onPressed: onGps,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:Colors.blue,
                        side: BorderSide(
                          color:Colors.blue,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        'Ligar GPS',
                        style: TextStyle(fontSize: width * 0.047, color: Colors.white),
                      ),
                    ),
                  ),
                ],

                SizedBox(height: height * 0.02),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:Colors.blue,
                    side: BorderSide(
                      color:Colors.blue,
                      width: 2,
                    ),
                  ),
                  onPressed: loadData,
                  child: Text(
                    loading ? "..." : "Carregar dados",
                    style: TextStyle(
                      fontSize: width * 0.047,
                      color:Colors.white,
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    side: const BorderSide(color: Colors.blue, width: 2),
                  ),
                  onPressed: resetData,
                  child: Text(
                    "Limpar dados",
                    style: TextStyle(
                      fontSize: width * 0.047,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Lista
          Expanded(
            child: ListView.builder(
              itemCount: dataResults.length,
              itemBuilder: (context, index) {
                return Align(
                  alignment: Alignment.center,
                  child: renderItem(dataResults[index], width, height),
                ); 
              },
            ),
          ),
        ],
      ),
    );
  }
}
