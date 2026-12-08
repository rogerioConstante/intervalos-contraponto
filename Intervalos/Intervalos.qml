//=========================================================================================\\
//  Contraponto Intervalos v0.24                                                           \\
//                                                                                         \\
//  Copyright (C)2024 Rogério Tavares Constante                                            \\
//                                                                                         \\
//  Este programa é um software livre: você pode redistribuir e/ou  modificar              \\
//  ele nos termos da GNU General Public License como publicada pela                       \\
//  Free Software Foundation, seja na versão 3 da licença, ou em qualquer outra posterior. \\
//                                                                                         \\
//  Este programa é distribuído com a intenção de que seja útil,                           \\
//  mas SEM NENHUMA GARANTIA; Veja a GNU para mais detalhes.                               \\
//                                                                                         \\
//  Uma cópia da GNU General Public License pode ser encontrada em                         \\
//  <http://www.gnu.org/licenses/>.                                                        \\
//                                                                                         \\
//=========================================================================================\\

import QtQuick 2.3
import QtQuick.Controls 2.15
import Qt.labs.platform
import MuseScore 3.0

MuseScore {
      menuPath: "Plugins.Contraponto.Intervalos"
      description: "Contraponto Intervalos.\nPlugin para analisar e escrever os intervalos em exercícios de contraponto."
      version: "0.24"

      //4.4 title: "Intervalos"
      //4.4 thumbnailName: "Intervalos.png"
      //4.4 categoryCode: "Contraponto"

      Component.onCompleted: {
        if (mscoreMajorVersion >= 4) {
            title = qsTr("Intervalos")
            thumbnailName = "Intervalos.png"
            categoryCode = "Contraponto"
        }
      }


// ----------------------------------------------------------------------------------------------------------------
MessageDialog {
  id: msgErros
  title: "Erros!"
  text: "-"
  property bool estado: false

  onAccepted: {
    msgErros.estado = false;
  }
}
// ---- variáveis globais ----
      property var vozes: [];
      property bool finaliza: false;
      property int naoClassificados: 0;

// ----------- funções ---------
function tpc2Int(st) { // converte a diferença de tpc (ciclo de quintas) no intervalo simples: "3m", "5J", "4a", "4aa", "Ud"...
  if (typeof st !== "number" || isNaN(st)) { return undefined; };
  var grau = ((st * 4) % 7 + 7) % 7;          // 0 = uníssono, 1 = 2ª, ..., 6 = 7ª
  var base = [0, 2, 4, -1, 1, 3, 5][grau];    // diferença de tpc do intervalo justo/maior
  var k = (st - base) / 7;                    // quantas alterações cromáticas em relação ao justo/maior
  var justo = (grau == 0 || grau == 3 || grau == 4);
  var q = "";
  if (justo) {
    if (k == 0) { q = "J"; } else if (k > 0) { for (var a = 0; a < k; a++) q += "a"; } else { for (var d = 0; d < -k; d++) q += "d"; };
  } else {
    if (k == 0) { q = "M"; } else if (k == -1) { q = "m"; }
    else if (k > 0) { for (var a = 0; a < k; a++) q += "a"; } else { for (var d = 0; d < -k-1; d++) q += "d"; };
  };
  return (grau == 0 ? "U" : String(grau + 1)) + q;
}

function mostraIntervalos() {
 naoClassificados = 0;
 curScore.startCmd();
 try {
 var cursor = curScore.newCursor();
 var voz, vozA, intAnterior;

 for (var voz1=0;voz1<vozes[1].nota.length;voz1++) { // percorre vozes - 1
  for (var voz2=voz1+1;voz2<vozes[1].nota.length;voz2++) { // percorre vozes - 2
   for (var x=0;x<vozes.length;x++) {	// percorre acordes
       cursor.rewind(0);
  	if (!cursor.segment) { cursor.rewind(0) };

    if (vozes[x].duração[voz1] > vozes[x].duração[voz2]) { voz = 1; vozA = voz2 } else { voz = 0; vozA = voz1};
    if (vozes[x].ligadura[vozA]) { voz = 1 - voz; };
    if (voz == 0) { voz = voz1; } else { voz = voz2; };

  if (vozes[x].nota[voz1] == 1000 || vozes[x].nota[voz2] == 1000) { var int1 = "erro"; }
   else {
    	var int2 = vozes[x].nota[voz1]-vozes[x].nota[voz2];  // intervalo em semitons
      if (int2 < 0) { var int1 = tpc2Int(vozes[x].tonal[voz2]-vozes[x].tonal[voz1]); int2 = int2 * -1; }
             else { var int1 = tpc2Int(vozes[x].tonal[voz1]-vozes[x].tonal[voz2]); };// intervalo simples: classificação
    if (int1 === undefined) {
      naoClassificados++;
      console.log("Intervalos: intervalo não classificado na posição " + vozes[x].posição[voz] + " (vozes " + (voz1+1) + " e " + (voz2+1) + ")");
      int1 = "erro";
    } else {
    var intA = int1.slice(0,1); var intB = int1.slice(1); // número e qualidade (a qualidade pode ter mais de uma letra: "aa", "dd") // calcula intervalos compostos e indica qtd oitavas através de '. 12ªJ = 5'J; 17ªM = 3''M.
	  if (intA == "U") {
	    if (int2 > 2) {
        var oitavas = Math.round(int2/12) - 1; // 11 = 8d, 12 = 8, 13 = 8a, 24 = 8', 25 = 8'a
         int1 = "8";
        for (var oit=0;oit<oitavas;oit++) {
         int1 = int1 + "'";
        };
      } else { int1 = intA;}
    } else if (int2 > 12) {
      if (int2 < 127) {
        var oitavas = Math.floor(int2/12);
         int1 = intA;
        for (var oit=0;oit<oitavas;oit++) {
         int1 = int1 + "'";
        };
      };
    } else { int1 = intA;};
    int1 = int1 + intB;
    };
    // -------------------------------- fim do calculo intervalos compostos
   };

    if (x > 0 && int1 == intAnterior && vozes[x].nota[voz1] == vozes[x-1].nota[voz1]) { continue; } else { intAnterior = int1; };

    cursor.staffIdx = Math.floor(vozes[x].trilha[voz] / 4);    // posicionar cursor para encontrar x
    while (cursor.tick < vozes[x].posição[voz]) { cursor.next(); };
    cursor.staffIdx = Math.floor(vozes[x].trilha[voz1] / 4);    // reposicionar cursor para impressao no y
//console.log(cursor.tick);

    var extraY =  (2 * (voz2 - voz1) - 2) - 1; // offset para posição eixo y de apresentação dos intervalos

    // if (x == 0 && vozes[1].tonal.length > 2) { var nome = newElement(Element.STAFF_TEXT); // indica entre quais vozes são os intervalos, antes do primeiro intervalo
    //               nome.text = "(" + (voz1+1) + " e " + (voz2+1) + "):";
    //               nome.offsetX = - 6;
    //               nome.offsetY = 3 + extraY;
    //               nome.placement = 1;
    //               nome.autoplace = false;
    //               cursor.add(nome); };

    var myText = newElement(Element.STAFF_TEXT);
        if ((!int1 && int1 !== 0) || int1 == "erro") { myText.text = ""; } else {
           if (int1.slice(-1) == "M" || int1.slice(-1) == "m" || int1.slice(-1) == "J" )
                { myText.text = int1.slice(0,(int1.length-1)); } else {
                  myText.text = int1;};
                };
        if (myText.text.length == 1) { myText.offsetX = 0.3; } else
        if (myText.text.length == 2) { myText.offsetX = 0.2; } else
        if (myText.text.length == 3) { myText.offsetX = 0.1; } else
        if (myText.text.length == 4) { myText.offsetX = 0; };
        if (vozes[1].tonal.length == 2) { myText.offsetY = 5 + extraY; } else { myText.offsetY = 3 + extraY; }
        myText.placement = 1;
        myText.autoplace = false;
        cursor.add(myText);
    };
   };
  };
 } catch (e) {
   console.log("Intervalos: erro ao escrever os intervalos: " + e);
   msgErros.text = "Erro ao escrever os intervalos:\n" + e + "\nOs intervalos já escritos foram mantidos.";
   msgErros.open();
 } finally {
   curScore.endCmd();
 };
 if (naoClassificados > 0) { console.log("Intervalos: " + naoClassificados + " intervalo(s) não classificado(s) ficaram em branco."); };
}

function carregarNotas() {

  console.log("Contraponto .............................................. Rogério Tavares Constante - 2024(c)")

  if (typeof curScore == 'undefined' || curScore == null) { // verifica se há partitura
     console.log("nenhuma partitura encontrada");
     msgErros.text = "Erro! \n Nenhuma partitura encontrada!";
                       msgErros.open(); finaliza = true; return; };

  //procura por uma seleção

  var pautaInicial;
  var pautaFinal;
  var posFinal;
  var posInicial;
  var processaTudo = false;
  vozes = [];
  var cursor = curScore.newCursor();

  cursor.rewind(1);

    if (!cursor.segment) {
       // no selection
       console.log("nenhuma seleção: processando toda partitura");
       processaTudo = true;
       pautaInicial = 0;
       pautaFinal = curScore.nstaves;

     } else {
       pautaInicial = cursor.staffIdx;
       posInicial = cursor.tick;
       cursor.rewind(2);
       pautaFinal = cursor.staffIdx + 1;
       posFinal = cursor.tick;
          if(posFinal == 0) {  // se seleção vai até o final da partitura, a posição do fim da seleção (rewind(2)) é 0.
          							// para poder calcular o tamanho do segmento, pega a última posição da partitura (lastSegment.tick) e adiciona 1.
          posFinal = curScore.lastSegment.tick + 1;
          }
       cursor.rewind(1);
    };

  // ------------------ inicializa variáveis de dados

            var seg = 0;
            var carregou;
            var trilha;
            var trilhaInicial = pautaInicial * 4;
            var trilhaFinal = pautaFinal * 4;

            // lê as informações da seleção (ou do documento inteiro, caso não haja seleção)

            if(processaTudo) { // posiciona o cursor no início
                  cursor.rewind(0);
            } else {
                  cursor.rewind(1);
            };

            var segmento = cursor.segment;

            var pausa = false;
            var anterior = null; // último registro lido (mesmo quando não gera posição nova: ex. nota ligada), base para notas que se prolongam

           while (segmento && (processaTudo || segmento.tick < posFinal)) {

           carregou = false;

             var voz = 0;

	          vozes[seg] = { nota: [], tonal: [], posição: [], duração: [], trilha: [], objeto: [], ligadura: []};

             // Passo 1: ler as notas e guardar em "vozes"
               for (trilha = trilhaInicial; trilha < trilhaFinal; trilha++) {
               	cursor.track = trilha;

            	  if (segmento.elementAt(trilha)) {
            	  	 if (segmento.elementAt(trilha).type == Element.REST) {
            	  	 	 if (seg == 0) { pausa = true;
                       vozes[seg].nota[voz] = 1000;
                       vozes[seg].tonal[voz] = 1000;
                       vozes[seg].trilha[voz] = trilha;
                       vozes[seg].posição[voz] = segmento.tick;
                       vozes[seg].duração[voz] = segmento.elementAt(trilha).duration.ticks;
                       vozes[seg].objeto[voz] = segmento.elementAt(trilha).rest;
                       vozes[seg].ligadura[voz] = true;
                       voz++;
                       carregou = true;
                       continue;
            	  	    } else {
                        vozes[seg].nota[voz] = anterior.nota[voz];
                        vozes[seg].tonal[voz] = anterior.tonal[voz];
                        vozes[seg].trilha[voz] = anterior.trilha[voz];
                        vozes[seg].posição[voz] = segmento.tick;
                        vozes[seg].duração[voz] = segmento.elementAt(trilha).duration.ticks;
                        vozes[seg].objeto[voz] = segmento.elementAt(trilha).rest;
                        vozes[seg].ligadura[voz] = true;
                        voz++;
                        carregou = true;
            	  	      continue; };

            	  	 } else if (segmento.elementAt(trilha).type == Element.CHORD) {
                     var duração = segmento.elementAt(trilha).duration.ticks;
                     var notas = segmento.elementAt(trilha).notes;
                     for (var j=notas.length-1; j>=0;j--) {
                       vozes[seg].nota[voz] = notas[j].pitch;
                       vozes[seg].tonal[voz] = notas[j].tpc1; // grafia de concerto (coerente com 'pitch', independe do modo Tom de concerto)
                       vozes[seg].trilha[voz] = trilha;
                       vozes[seg].posição[voz] = segmento.tick;
                       vozes[seg].duração[voz] = duração;
                       vozes[seg].objeto[voz] = notas[j];
                       if (notas[j].tieBack) { vozes[seg].ligadura[voz] = true; } else { vozes[seg].ligadura[voz] = false; }

                       voz++;
                       carregou = true;

                     };
                   };
                 } else {

                   if (anterior) {

					     for (var y=0; y<anterior.nota.length;y++) {
						    if (trilha == anterior.trilha[y]) {
						    	if ((anterior.duração[y] + anterior.posição[y]) > segmento.tick) { var prolonga = true; } else { var prolonga = false; };
						    if (prolonga)  {
						        vozes[seg].nota[voz] = anterior.nota[y];
	                  vozes[seg].tonal[voz] = anterior.tonal[y];
	                  vozes[seg].trilha[voz] = anterior.trilha[y];
	                  vozes[seg].posição[voz] = segmento.tick;
	                  vozes[seg].duração[voz] = anterior.duração[y] - (segmento.tick - anterior.posição[y]);
	                  vozes[seg].objeto[voz] = anterior.objeto[y];
								    vozes[seg].ligadura[voz] = true;

						        voz++;
						        carregou = true;
							   };
							   break;
						    };
					     };
					  };
                };
              };

              if (carregou) {
                 anterior = vozes[seg];
                 var menorDura = 0;
                 for (var i=1;i<vozes[seg].nota.length;i++) {
                 	 if (vozes[seg].duração[i] < vozes[seg].duração[menorDura]) { menorDura =  i};
                 };

                 cursor.track = vozes[seg].trilha[menorDura];
                 console.log(seg, "-", "trilha", cursor.track, ":", vozes[seg].nota[0], "(", vozes[seg].duração[0], ")", vozes[seg].nota[1], "(", vozes[seg].duração[1], ")",
                              vozes[seg].nota[2], "(", vozes[seg].duração[2], ")", vozes[seg].nota[3], "(", vozes[seg].duração[3], ")" );
                 if (seg > 0) {
                   for (var i=0;i<vozes[seg].nota.length;i++) {
                     if (vozes[seg].nota[i] != vozes[seg-1].nota[i]) { seg++; break; };
                   };
                 } else { seg++; };
              };
        		  cursor.next(); segmento = cursor.segment;

           };
  //  if (pausa) { vozes.splice(0, 1); pausa = false; };

   if (seg == 0) { msgErros.text += "Nenhum acorde carregado!!\n";
                        msgErros.estado=true; (typeof(quit) === 'undefined' ? Qt.quit : quit)(); };

}
// --------------------------------------

  onRun: {

     finaliza = false;
     msgErros.text = "";
     msgErros.estado = false;

     carregarNotas();
     if (finaliza) { (typeof(quit) === 'undefined' ? Qt.quit : quit)(); };
     mostraIntervalos();

  } // fecha onRun
} // fecha função Musescore
