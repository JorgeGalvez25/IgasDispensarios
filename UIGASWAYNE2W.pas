unit UIGASWAYNE2W;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, SvcMgr, Dialogs,
  OoMisc, AdPort, ScktComp, IniFiles, ActiveX, ComObj, Ulibgral, Variants,
  ExtCtrls, CRCs, uLkJSON, IdHashMessageDigest, IdHash;

  const
    MCxP=4;  
    MaxReintentosTotal = 3;
    MaxFallasEstatus = 3;   // Sondeos sin respuesta antes de reportar sin comunicacion
    SegReintentoSinCom = 10; // Segundos entre sondeos de una posicion sin comunicacion
    SegReintentoNuncaCom = 45; // Igual, para una posicion que nunca ha respondido
    ToleranciaPresetPesos = 0.10;  // Excedente sobre el preset antes de detener la venta
    ToleranciaPresetLitros = 0.02;

type
  Togcvdispensarios_wayne2w = class(TService)
    pSerial: TApdComPort;
    Timer1: TTimer;
    pSerial2: TApdComPort;
    Timer2: TTimer;
    ClientSocket1: TClientSocket;
    procedure ServiceExecute(Sender: TService);
    procedure pSerialTriggerAvail(CP: TObject; Count: Word);
    procedure pSerialTriggerData(CP: TObject; TriggerHandle: Word);
    procedure Timer1Timer(Sender: TObject);
    procedure pSerial2TriggerAvail(CP: TObject; Count: Word);
    procedure ServiceStop(Sender: TService; var Stopped: Boolean);
    procedure ServiceShutdown(Sender: TService);
    procedure ServiceDestroy(Sender: TObject);
    procedure pSerial2TriggerData(CP: TObject; TriggerHandle: Word);
    procedure Timer2Timer(Sender: TObject);
    procedure ClientSocket1Connect(Sender: TObject;
      Socket: TCustomWinSocket);
    procedure ClientSocket1Disconnect(Sender: TObject;
      Socket: TCustomWinSocket);
    procedure ClientSocket1Read(Sender: TObject; Socket: TCustomWinSocket);
  private
    { Private declarations }
    WtwDivImporte:Integer;
    WtwDivLitros:Integer;
    GtwTimeout:Integer;
    GtwTiempoCmnd:Integer;
    GtwIntentos:Integer;
    WtwPosIniExt:Integer;
    PosCiclo,MangCiclo,
    ls,ContLeeVenta,
    NumPaso         :integer;
    srespuesta : string;
    srespuesta2 : string;
    iBytesEsperados : integer;
    bListo, bListo2,
    bEndOfText, bLineFeed : boolean;
    etTimeOut : EventTimer;
    etTimeOut2 : EventTimer;
    wTriggerEOT, wTriggerLF : word;
    SwAplicaCmnd,
    SwInicio,
    SwBring,
    SwEspera      :boolean;
    CmndNuevo     :Boolean;
    ContadorAlarma:Integer;
    HoraEspera, HoraArranque, horaAct  :TDateTime;
    SwPasoBien :boolean;
    conectado, respJson:Boolean;
    SwModoEmulacion:Boolean;
    rootJSON : TlkJSONbase;
    socketResponse : TCustomWinSocket;
    GSentinelKey : string;     { Llave HASP leida del .ini }
    function  TransmiteComando1(DataBlock:string):boolean;
    function  TransmiteComando2(DataBlock:string):boolean;
    function  PuedeSondear(xPosCarga:integer):boolean;
    function  EmuPrecioVenta(const xPosCarga, xComb: Integer): Real;
    function  EmuCombustibleAleatorio(const xPosCarga: Integer): Integer;
    function  EmuEsperaProxVentaSeg(const xPosCarga: Integer): Integer;
    function  EmuImporteVentaFicticia: Real;
    procedure EmuProgramaProxVenta(const xPosCarga: Integer; const Inicial: Boolean);
    procedure EmuConfiguraVenta(const xPosCarga, xComb, xPresetTipo: Integer;
      const xPresetMonto: Real; const xVentaFicticia: Boolean);
    procedure EmuIniciaVentaFicticia(const xPosCarga: Integer);
  public
    ListaLog:TStringList;
    ListaLogPetRes:TStringList;
    ListaComandos:TStringList;
    rutaLog:string;
    detenido:Boolean;
    estado:Integer;
    mapeoMangueras:String;
    xTurnoSocket:Integer;
    ListaCmnd    :TStrings;
    FolioCmnd   :integer;
    horaLog:TDateTime;
    minutosLog:Integer;
    function GetServiceController: TServiceController; override;
    procedure Responder(resp:string);
    procedure AgregaLog(lin:string);
    procedure AgregaLogPetRes(lin: string);
    function CRC16(Data: AnsiString): AnsiString;
    procedure GuardaLogComandos;
    function AgregaPosCarga(posiciones: TlkJSONbase):string;
    function IniciaPSerial(datosPuerto:string):string;
    function IniciaPSerial2(datosPuerto:string):string;
    procedure Inicializar(folio:Integer; msj: string);
    procedure LiberaInicializacion;
    function NoElemStrEnter(xstr:string):word;
    function ExtraeElemStrEnter(xstr:string;ind:word):string;
    function MD5(const usuario: string): string;
    function EjecutaComando(xCmnd:string):integer;
    function TransaccionPosCarga(msj: string): string;
    function ObtenerEstado: string;
    function ResultadoComando(xFolio:integer):string;
    function  LeePrecios(xPosCarga : integer): boolean;
    function  PosicionRecibida(xPosCarga: integer): boolean;
    function  DameEstatus(xPosCarga:integer) : integer;
    function  ReanudaDespacho(xPosCarga: integer) : boolean;
    function  DetenerDespacho(xPosCarga : integer) : boolean;
    function  EnviaSaleEnd(xPosCarga: integer; xActiva: boolean) : boolean;
    procedure EstatusDispensarios;
    function  DameLecturas(xPosCarga : integer; var rLitros, rPrecio, rPesos : real; xFinal : boolean) : boolean;
    function  LeeVolumen(xPosCarga : integer; var rLitros : real) : boolean;
    function  LeeDigitos78(xPosCarga : integer; var xPesos, xLitros : integer) : boolean;
    procedure CorrigeDesbordeImporte(xPosCarga : integer; var rLitros, rPrecio, rPesos : real);
    function  DameTotal(xPosCarga,xPos : integer; var rTotalLitros: real) : boolean;
    function  Autoriza(xPosCarga: integer) : boolean;
    function  AutorizaPm(xPosCarga,xPm: integer) : boolean;
    function  EnviaPresetPesosBomba(xPosCarga,xTipoPreset: integer; xValor: real) : boolean;
    procedure ProcesaComandos;
    function ValidaCifra(xvalor:real;xenteros,xdecimales:byte):string;
    function ConvierteImporteALitros(xpos,xcomb:integer;ximporte:real;var xlitros:real):string;
    procedure IniciaVigilanciaPreset(xPosCarga:integer);
    procedure VigilaPresetExcedido(xPosCarga:integer);
    function PosicionDeCombustible(xpos,xcomb:integer):integer;
    function  CambiaPrecios(xPosCarga : integer): boolean;
    procedure AvanzaPosCiclo;
    procedure PonPuertoPos(xpos:integer);
    procedure Bloquear(folio:Integer; msj: string);
    procedure Desbloquear(folio:Integer; msj: string);
    procedure Detener(folio:Integer);
    procedure Iniciar(folio:Integer);
    procedure Shutdown(folio:Integer);
    procedure AutorizarVenta(folio:Integer; msj: string);
    procedure DetenerVenta(folio:Integer; msj: string);
    procedure ReanudarVenta(folio:Integer; msj: string);
    procedure RespuestaComando(folio:Integer; msj: string);
    procedure ObtenerLog(folio:Integer; r: Integer);
    procedure ObtenerLogPetRes(folio:Integer; r: Integer);
    procedure ActivaModoPrepago(folio:Integer; msj:string);
    procedure DesactivaModoPrepago(folio:Integer; msj:string);
    procedure FinVenta(folio:Integer; msj: string);
    procedure Terminar(folio:Integer);
    procedure IniciaPrecios(folio:Integer; msj:string);
    procedure GuardarLog(folio:Integer);
    procedure GuardarLogPetRes(folio:Integer);
    procedure TotalesBomba(folio:Integer; msj: string);
    procedure Login(folio:Integer; mensaje:string);
    procedure Logout(folio:Integer);
    procedure ActualizaCampoJSON(xpos:Integer; campo:string; valor:Variant);
    procedure AddPeticionJSON(const aFolio: Integer; const aResultado : string);
    procedure ApplyTotalLitrosToJSON(const xpos: Integer; const TotalLitros: array of Real);
    procedure SetEstadoJSON(const AEstado: Integer);
    procedure AvanzaEmulacion;
    { Public declarations }
  end;

type
     tiposcarga = record
       SwDesHabil,
       SwRecibida   :boolean; // Fue incluida en INITIALIZE y se puede sondear
       DivImporte,
       DivLitros,
       estatus,
       estatusant   :integer;
       importe,
       volumen,
       precio       :real;
       Isla,
       xCiclo,
       PosActual    :integer; // Posicion del combustible en proceso: 1..NoComb
       NoComb       :integer; // Cuantos combustibles hay en la posicion
       TComb        :array[1..MCxP] of integer; // Claves de los combustibles
       TPosx        :array[1..MCxP] of integer;
       TPrecio      :array[1..MCxP] of real;
       TMang        :array[1..MCxP] of integer;
       TotalLitros  :array[1..MCxP] of real;
       SwLeeTotales :array[1..MCxP] of boolean;
       SwTotalesLeidos :boolean; // totales en memoria sin despacho posterior
       ReintentosTotal :array[1..MCxP] of integer; // portado desde version X

       TCambioPrecN1:boolean;
       TNuevoPrec   :array[1..MCxP] of real;

       MontoPreset    :string;

       swprec,
       swdesp,
       swcargando     :boolean;
       ModoOpera      :string[8];
       EsperaFinVenta :integer;

       SwStatusFV,
       SwVentaPagada, // portado desde version X
       SwLecturaFinalPendiente,
       SwLeeVenta,
       SwLeePrecios,
       SwCambiaPrecio,
       SwPreset2,
       SwPreset       :boolean;
       TipoPreset,
       PosPreset      :integer;
       ValorPreset    :real;
       SwVigilaPreset   :boolean; // Venta en curso autorizada con preset
       TipoPresetVenta  :integer;
       ValorPresetVenta :real;
       PosMangLev     :integer;
       MangActual:Integer;
       CombActual:Integer;
       HoraOcc:TDateTime;
       Avanzar:Integer;
       SinComunicacion: Boolean;
       FallasEstatus: Integer;
       HoraDesconexion: TDateTime;
       ComunicoAlgunaVez: Boolean; // Respondio al menos una vez desde INITIALIZE
       PresetBloqLog: Boolean; // Ya se registro que el preset pendiente no se envio
       SwTransAbierta: Boolean;   // Bomba In Use y sin pistola con la venta ya cobrada
       SwSaleEndActivo: Boolean;  // Se activo Sale End en la bomba y falta desactivarlo
       HoraSaleEnd: TDateTime;    // Ultimo envio de Sale End
     end;

     RegCmnd = record
       SwActivo   :boolean;
       folio      :integer;
       hora       :TDateTime;
       Comando    :string[80];
       SwResp,
       SwNuevo    :boolean;
       Respuesta  :string[80];
     end;

     { Datos de emulacion por posicion de carga }
     TEmuPos = record
       PresetMonto  : Real;      // Monto objetivo (importe o litros)
       PresetTipo   : Integer;   // 1=importe, 2=litros, 0=libre
       PrecioVenta  : Real;      // Precio por litro de la venta en curso
       CombVenta    : Integer;   // Combustible de la venta
       FlujoLps     : Real;      // Flujo simulado en litros/segundo
       HoraUltTick  : TDateTime; // Hora del ultimo avance
       HoraTransic  : TDateTime; // Hora de la ultima transicion de estado
       HoraProxVenta: TDateTime; // Proxima venta ficticia programada
       VentaFicticia: Boolean;   // True cuando la venta fue generada por emulacion
     end;

type
  TMetodos = (
    NOTHING_e, INITIALIZE_e,PARAMETERS_e,
    LOGIN_e, LOGOUT_e,PRICES_e,
    AUTHORIZE_e,STOP_e, START_e, SELFSERVICE_e,
    FULLSERVICE_e, BLOCK_e, UNBLOCK_e,
    PAYMENT_e, TRANSACTION_e, STATUS_e,
    TOTALS_e, HALT_e, RUN_e, SHUTDOWN_e,
    TERMINATE_e, STATE_e, TRACE_e,
    SAVELOGREQ_e, RESPCMND_e, LOG_e, LOGREQ_e);

var
  ogcvdispensarios_wayne2w: Togcvdispensarios_wayne2w;
  DetenerPresetExcedido :Boolean; // Detiene ventas que rebasan su preset (ini: DetenerPresetExcedido=Si)
  ProtocoloExtendido :Boolean; // Importe y presets de 7 digitos, iGEM1 (ini: ProtocoloExtendido=Si)
  EnterosPresetPesos,
  EnterosPresetLitros :byte;   // Enteros admitidos en presets segun el protocolo
  TPosCarga:array[1..100] of tiposcarga;
  EmuPos:array[1..100] of TEmuPos;
  TabCmnd  :array[1..200] of RegCmnd;
  LPrecios  :array[1..4] of Double;
  StCiclo,
  SegmActual,
  MaxPosCarga:integer;
  EstatusAnterior,
  StrCiclo,
  EstatusActual  :string;
  PreciosInicio :Boolean;
  Token        :string;

implementation

uses
  TypInfo, StrUtils, Math, DateUtils, UVersionModulo;

{$R *.DFM}

function DamePosOrdinal(xPosCarga,xPos:integer):integer;
var i:integer;
begin
  i:=1;
  while (TPosCarga[xPosCarga].TPosx[i]<>xPos)and(i<4) do
    inc(i);
  if i<=4 then
    result:=i
  else result:=0;
end;

function LeeTotalPosCiclo(xPos:integer; var xmang:integer):boolean;
begin
  with TPosCarga[xPos] do begin
    xMang:=NoComb;
    while xMang>0 do begin
      if SwLeeTotales[xMang] then
        Break;
      dec(xMang);
    end;
    result:=xMang>0;
  end;
end;

function ExtraeBCD(xstr:string;xini,xfin:integer):real;
var i:integer;
    ss:string;
begin
  i:=xfin;
  ss:='';
  while i>=xini do begin
    ss:=ss+ExtraeElemStrSep(xstr,i,' ');
    dec(i);
  end;
  result:=strtoint(ss);
end;

function ConvierteBCD(xvalor:real;xlong:integer):string;
var xstr,xres,ss:string;
    i,nc,nn,num:integer;
begin
  num:=trunc(xvalor+0.5);
  xstr:=inttoclavenum(num,xlong);
  nc:=xlong div 2;
  xres:='';
  for i:=1 to nc do begin
    ss:=copy(xstr,xlong-2*i+1,2);
    nn:=StrToIntDef(ss[1],0)*16+StrToIntDef(ss[2],0);
    xres:=xres+char(nn);
  end;
  result:=xres;
end;

// Entero en binario, byte menos significativo primero
function ConvierteBinario(xvalor:real;xbytes:integer):string;
var num,i:integer;
begin
  num:=trunc(xvalor+0.5);
  result:='';
  for i:=1 to xbytes do begin
    result:=result+char(num and $FF);
    num:=num shr 8;
  end;
end;


function EmpacaWayne(xss:string):string;
var ss2:string;
    long,i:integer;
begin
  long:=length(xss);
  if not (long in [1,5]) then begin
    result:='';
    exit;
  end;
  ss2:='';
  for i:=1 to long do begin
    ss2:=ss2+xss[i]+char(255-ord(xss[i]));
  end;
  result:=#0#0+ss2+#255;
end;

function DesEmpacaWayne(xss:string):string;
var 
  long, i: integer;
  bNormal, bInverso: byte;
begin
  result:='';
  long:=length(xss);

  if (long=13) and (xss[1]=#0) and (xss[2]=#0) and (xss[13]=#255) then begin
    for i := 0 to 4 do begin
      bNormal  := ord(xss[3 + (i * 2)]);
      bInverso := ord(xss[4 + (i * 2)]);

      if (bNormal + bInverso) <> 255 then 
        exit;
    end;
    result:=xss[3]+xss[5]+xss[7]+xss[9]+xss[11];
  end;
end;

function ControlByte(xpos,xcmnd:integer):integer;
begin
  if (xpos<=31)and(xcmnd<=7) then
    result:=xpos*8+xcmnd
  else
    result:=0;
end;

procedure ServiceController(CtrlCode: DWord); stdcall;
begin
  ogcvdispensarios_wayne2w.Controller(CtrlCode);
end;

function Togcvdispensarios_wayne2w.GetServiceController: TServiceController;
begin
  Result := ServiceController;
end;

procedure Togcvdispensarios_wayne2w.ServiceExecute(Sender: TService);
var
  config:TIniFile;
begin
  try
    config:= TIniFile.Create(ExtractFilePath(ParamStr(0)) +'PDISPENSARIOS.ini');
    Randomize;
    rutaLog:=config.ReadString('CONF','RutaLog','C:\ImagenCo');
    minutosLog:=StrToInt(config.ReadString('CONF','MinutosLog','0'));
    ClientSocket1.Host:=ExtraeElemStrSep(config.ReadString('CONF','ServidorSocket','127.0.0.1:1004'), 1, ':');
    ClientSocket1.Port:=StrToInt(ExtraeElemStrSep(config.ReadString('CONF','ServidorSocket','127.0.0.1:1004'), 2, ':'));
    mapeoMangueras:=config.ReadString('CONF','MapeoMangueras','');
    DetenerPresetExcedido:=UpperCase(config.ReadString('CONF','DetenerPresetExcedido',''))='SI';
    ProtocoloExtendido:=UpperCase(config.ReadString('CONF','ProtocoloExtendido',''))='SI';
    if ProtocoloExtendido then begin
      EnterosPresetPesos:=5;   // 99999.99
      EnterosPresetLitros:=4;  // 9999.99
    end
    else begin
      EnterosPresetPesos:=4;   // 9999.99
      EnterosPresetLitros:=3;  // 999.99
    end;
    GSentinelKey:=config.ReadString('CONF','Licencia','');  { Llave HASP }
    ListaCmnd:=TStringList.Create;
    detenido:=True;
    estado:=-1;
    horaLog:=Now;
    HoraArranque:=Now;
    ListaLog:=TStringList.Create;
    ListaLogPetRes:=TStringList.Create;
    ListaComandos:=TStringList.Create;
    rootJSON:=TlkJSONObject.Create;
    SetEstadoJSON(estado);

    while not Terminated do
      ServiceThread.ProcessRequests(True);
    ClientSocket1.Active := False;
  except
    on e:exception do begin
      ListaLog.Add('Error al iniciar servicio: '+e.Message);
      ListaLog.SaveToFile(rutaLog+'\LogDispPetRes'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
      GuardarLog(0);
      if ListaLogPetRes.Count>0 then
        GuardarLogPetRes(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.AgregaLog(lin: string);
var lin2:string;
    i:integer;
begin
  try
    lin2:=FechaHoraExtToStr(now)+' ';
    for i:=1 to length(lin) do
      case lin[i] of
        #1:lin2:=lin2+'<SOH>';
        #2:lin2:=lin2+'<STX>';
        #3:lin2:=lin2+'<ETX>';
        #6:lin2:=lin2+'<ACK>';
        #21:lin2:=lin2+'<NAK>';
        #23:lin2:=lin2+'<ETB>';
        else lin2:=lin2+lin[i];
      end;
    while ListaLog.Count>10000 do
      ListaLog.Delete(0);
    ListaLog.Add(lin2);
  except
    on e:Exception do begin
      AgregaLog('Error AgregaLog: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.AgregaLogPetRes(lin: string);
var lin2:string;
    i:integer;
begin
  try
    lin2:=FechaHoraExtToStr(now)+' ';
    for i:=1 to length(lin) do
      case lin[i] of
        #1:lin2:=lin2+'<SOH>';
        #2:lin2:=lin2+'<STX>';
        #3:lin2:=lin2+'<ETX>';
        #6:lin2:=lin2+'<ACK>';
        #21:lin2:=lin2+'<NAK>';
        #23:lin2:=lin2+'<ETB>';
        else lin2:=lin2+lin[i];
      end;
    while ListaLogPetRes.Count>10000 do
      ListaLogPetRes.Delete(0);
    ListaLogPetRes.Add(lin2);
  except
    on e:Exception do begin
      AgregaLog('Error AgregaLogPetRes: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.CRC16(Data: AnsiString): AnsiString;
var
  aCrc:TCRC;
  pin : Pointer;
  insize:Cardinal;
begin
  try
    insize:=Length(Data);
    pin:=@Data[1];
    aCrc:=TCRC.Create(CRC16Desc);
    aCrc.CalcBlock(pin,insize);
    Result:=UpperCase(IntToHex(aCrc.Finish,4));
    aCrc.Destroy;
  except
    on e:Exception do begin
      AgregaLog('Error CRC16: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.Responder(resp: string);
begin
  try
    if Assigned(socketResponse) then begin
      socketResponse.SendText(resp);
      socketResponse:=nil;
    end
    else
      ClientSocket1.Socket.SendText(resp);

    AgregaLogPetRes('E '+resp);
  except
    on e:Exception do begin
      AgregaLog('Se perdio comunicacion con Bridge Responder');
      GuardarLog(0);
      conectado:=False;
      ClientSocket1.Active:=False;
      Timer1.Enabled:=False;
      Timer2.Enabled:=True; 
      AgregaLogPetRes('False|Excepcion: '+e.Message+'|');
      GuardarLogPetRes(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.GuardaLogComandos;
var
  i:Integer;
begin
  try
    ListaComandos.Clear;
    for i:=1 to 200 do begin
      with TabCmnd[i] do begin
        if SwActivo then
          ListaComandos.Add(FechaHoraExtToStr(hora)+' Folio: '+IntToClaveNum(folio,3)+' Comando: '+Comando);
      end;
    end;
    ListaComandos.SaveToFile(rutaLog+'\LogDispComandos'+FiltraStrNum(FechaHoraExtToStr(Now))+'.txt');
  except
    on e:Exception do
      Exception.Create('GuardaLogComandos: '+e.Message);
  end;
end;

function Togcvdispensarios_wayne2w.AgregaPosCarga(
  posiciones: TlkJSONbase): string;
var
  i,j,xpos,xcomb,xc:integer;
  mangueras:TlkJSONbase;
  posArr  : TlkJSONlist;
  posObj      : TlkJSONObject;
  hosesArr    : TlkJSONlist;
  hoseObj     : TlkJSONObject;
begin
  try
    if not detenido then begin
      Result:='False|Es necesario detener el proceso antes de inicializar las posiciones de carga|';
      Exit;
    end;
    EstatusAnterior:='';
    MaxPosCarga:=0;
    xc:=0;
    for i:=1 to 32 do with TPosCarga[i] do begin
      xCiclo:=xc;
      inc(xc);
      if xc>2 then
        xc:=0;
      DivImporte:=WtwDivImporte;
      DivLitros:=WtwDivLitros;
      estatus:=0;
      estatusant:=0;
      HoraOcc:=0;
      NoComb:=0;
      SwPreset:=false;
      SwPreset2:=false;
      PosPreset:=0;
      PresetBloqLog:=false;
      TipoPreset:=0;
      ValorPreset:=0;
      SwVigilaPreset:=false;
      PosMangLev:=0;
      importe:=0;
      volumen:=0;
      precio:=0;
      PosActual:=1;
      Esperafinventa:=0;
      Avanzar:=Random(3);
      SwCargando:=false;
      swdesp:=false;
      for j:=1 to MCxP do begin
        TotalLitros[j]:=0;
        TNuevoPrec[j]:=0;
        SwLeeTotales[j]:=true;
        ReintentosTotal[j]:=0;
        TPrecio[j]:=0;
      end;
      SwTotalesLeidos:=false;
      SwDeshabil:=false;
      SwRecibida:=false;
      ModoOpera:='Prepago';
      SwLeeVenta:=true;
      SwStatusFV:=false;
      SwVentaPagada:=false;
      SwTransAbierta:=false;
      SwSaleEndActivo:=false;
      HoraSaleEnd:=0;
      SwLecturaFinalPendiente:=false;
      SwCambiaPrecio:=false;
      SwLeePrecios:=true;
      SinComunicacion:=false;
      FallasEstatus:=0;
      HoraDesconexion:=0;
      ComunicoAlgunaVez:=false;
    end;

    // Se reutiliza el nodo PosCarga para no duplicarlo al reinicializar
    posArr := TlkJSONlist(rootJSON.Field['PosCarga']);
    if posArr = nil then begin
      posArr := TlkJSONlist.Create;
      TlkJSONobject(rootJSON).Add('PosCarga', posArr);
    end
    else
      while posArr.Count>0 do
        posArr.Delete(0);

    for i:=0 to posiciones.Count-1 do begin
      xpos:=posiciones.Child[i].Field['DispenserId'].Value;
      if xpos>MaxPosCarga then
        MaxPosCarga:=xpos;
      if (xpos in [1..32]) then begin
        with TPosCarga[xpos] do begin
          SwRecibida:=true;
          if posiciones.Child[i].Field['OperationMode'].Value='SELFSERVICE' then
            ModoOpera:='Prepago'
          else
            ModoOpera:='Normal';

          posObj := TlkJSONObject.Create;
          posObj.Add('DispenserId', xpos);
          posObj.Add('HoraOcc', FormatDateTime('yyyy-mm-dd',HoraOcc)+'T'+FormatDateTime('hh:nn',HoraOcc));
          posObj.Add('Manguera', 0);
          posObj.Add('Combustible', 0);
          posObj.Add('Estatus', 0);
          posObj.Add('Importe', 0);
          posObj.Add('Volumen', 0);
          posObj.Add('Precio', 0);

          hosesArr := TlkJSONlist.Create;

          mangueras:=posiciones.Child[i].Field['Hoses'];
          for j:=0 to mangueras.Count-1 do begin
            xcomb:=mangueras.Child[j].Field['ProductId'].Value;
            // Cada manguera ocupa su lugar, aunque repita producto
            if NoComb<MCxP then begin
              inc(NoComb);
              TComb[NoComb]:=xcomb;
              TMang[NoComb]:=mangueras.Child[j].Field['HoseId'].Value;
              if mapeoMangueras<>'' then
                TPosx[NoComb]:=StrToInt(ExtraeElemStrSep(ExtraeElemStrSep(mapeoMangueras,xpos,';'),TMang[NoComb],','))
              else
                TPosx[NoComb]:=mangueras.Child[j].Field['HoseId'].Value;

              hoseObj := TlkJSONObject.Create;
              hoseObj.Add('HoseId',TMang[NoComb]);
              hoseObj.Add('ProductId', xcomb);
              hoseObj.Add('Total', 0);
              hosesArr.Add(hoseObj);
            end;
          end;
          posObj.Add('Hoses', hosesArr);
        end;
        posArr.Add(posObj);
      end;
    end;

    // El protocolo de estatus es posicional. Conservamos los huecos hasta la
    // posicion maxima recibida, pero sin mangueras ni comunicacion con ellos.
    for xpos:=1 to MaxPosCarga do
      if not TPosCarga[xpos].SwRecibida then begin
        posObj := TlkJSONObject.Create;
        posObj.Add('DispenserId', xpos);
        posObj.Add('HoraOcc', FormatDateTime('yyyy-mm-dd',TPosCarga[xpos].HoraOcc)+
          'T'+FormatDateTime('hh:nn',TPosCarga[xpos].HoraOcc));
        posObj.Add('Manguera', 0);
        posObj.Add('Combustible', 0);
        posObj.Add('Estatus', 0);
        posObj.Add('Importe', 0);
        posObj.Add('Volumen', 0);
        posObj.Add('Precio', 0);
        hosesArr := TlkJSONlist.Create;
        posObj.Add('Hoses', hosesArr);
        posArr.Add(posObj);
      end;
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

function Togcvdispensarios_wayne2w.IniciaPSerial(
  datosPuerto: string): string;
var
  puerto:string;
begin
  try
    if pSerial.Open then begin
      Result:='False|El puerto ya se encontraba abierto|';
      Exit;
    end;

    puerto:=ExtraeElemStrSep(datosPuerto,2,',');
    if Length(puerto)>=4 then begin
      if StrToIntDef(Copy(puerto,4,Length(puerto)-3),-99)=-99 then begin
        Result:='False|Favor de indicar un numero de puerto correcto|';
        Exit;
      end
      else
        pSerial.ComNumber:=StrToInt(Copy(puerto,4,Length(puerto)-3));
    end
    else begin
      if StrToIntDef(ExtraeElemStrSep(datosPuerto,2,','),-99)=-99 then begin
        Result:='False|Favor de indicar un numero de puerto correcto|';
        Exit;
      end
      else
        pSerial.ComNumber:=StrToInt(ExtraeElemStrSep(datosPuerto,2,','));
    end;

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,3,','),-99)=-99 then begin
      Result:='False|Favor de indicar los baudios correctos|';
      Exit;
    end
    else
      pSerial.Baud:=StrToInt(ExtraeElemStrSep(datosPuerto,3,','));

    if ExtraeElemStrSep(datosPuerto,4,',')<>'' then begin
      case ExtraeElemStrSep(datosPuerto,4,',')[1] of
        'N':pSerial.Parity:=pNone;
        'E':pSerial.Parity:=pEven;
        'O':pSerial.Parity:=pOdd;
        else begin
          Result:='False|Favor de indicar una paridad correcta [N,E,O]|';
          Exit;
        end;
      end;
    end
    else begin
      Result:='False|Favor de indicar una paridad [N,E,O]|';
      Exit;
    end;

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,5,','),-99)=-99 then begin
      Result:='False|Favor de indicar los bits de datos correctos|';
      Exit;
    end
    else
      pSerial.DataBits:=StrToInt(ExtraeElemStrSep(datosPuerto,5,','));

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,6,','),-99)=-99 then begin
      Result:='False|Favor de indicar los bits de paro correctos|';
      Exit;
    end
    else
      pSerial.StopBits:=StrToInt(ExtraeElemStrSep(datosPuerto,6,','));
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

procedure Togcvdispensarios_wayne2w.Inicializar(folio:Integer; msj: string);
var
  js: TlkJSONBase;
  consolas,dispensarios,productos: TlkJSONbase;
  i,productID: Integer;
  datosPuerto, variables, variable, resultado:string;
begin
  try
    // Un INITIALIZE con el servicio ya inicializado lo reinicia con la nueva configuracion
    if estado>-1 then begin
      AgregaLog('INITIALIZE con servicio inicializado (estado '+IntToStr(estado)+'), se reinicializa');
      LiberaInicializacion;
    end;

    js := TlkJSON.ParseText(ExtraeElemStrSep(msj,1,'|'));
    variables:=ExtraeElemStrSep(msj,2,'|');

    WtwDivImporte:=100;
    WtwDivLitros:=100;
    GtwTimeout:=300;
    GtwTiempoCmnd:=50;
    GtwIntentos:=2;
    WtwPosIniExt:=999;
    SwModoEmulacion:=False;
    for i:=1 to NoElemStrEnter(variables) do begin
      variable:=ExtraeElemStrEnter(variables,i);
      if UpperCase(ExtraeElemStrSep(variable,1,'='))='WTWDIVIMPORTE' then
        WtwDivImporte:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),0)
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='WTWDIVLITROS' then
        WtwDivLitros:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),0)
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='GTWTIMEOUT' then
        GtwTimeout:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),0)
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='GTWTIEMPOCMND' then
        GtwTiempoCmnd:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),0)
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='GTWINTENTOS' then
        GtwIntentos:=Max(1,StrToIntDef(ExtraeElemStrSep(variable,2,'='),2))
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='WTWPOSINIEXT' then
        WtwPosIniExt:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),0)
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='MODOEMULACION' then
        SwModoEmulacion:=UpperCase(ExtraeElemStrSep(variable,2,'='))='SI';
    end;

    if SwModoEmulacion then
      AgregaLog('*** MODO EMULACION ACTIVO ***');

    consolas := js.Field['Consoles'];

    { En modo emulacion no se abre el puerto serial }
    if not SwModoEmulacion then begin
      for i:=0 to consolas.Count-1 do begin
        datosPuerto:=VarToStr(consolas.Child[i].Field['Connection'].Value);

        if (i>0) and (WtwPosIniExt>0) then
          resultado:=IniciaPSerial2(datosPuerto)
        else
          resultado:=IniciaPSerial(datosPuerto);

        if resultado<>'' then begin
          AddPeticionJSON(folio, resultado);
          Exit;
        end;
      end;
    end
    else
      AgregaLog('EMU: Puerto serial omitido');

    dispensarios := js.Field['Dispensers'];

    resultado:=AgregaPosCarga(dispensarios);

    if resultado<>'' then begin
      AddPeticionJSON(folio, resultado);
      Exit;
    end;

    productos := js.Field['Products'];

    for i:=0 to productos.Count-1 do begin
      productID:=productos.Child[i].Field['ProductId'].Value;
      if productos.Child[i].Field['Price'].Value<0 then begin
        resultado:='False|El precio '+IntToStr(productID)+' es incorrecto|';
        AddPeticionJSON(folio, resultado);
        Exit;
      end;
      LPrecios[productID]:=productos.Child[i].Field['Price'].Value;    
    end;
    PreciosInicio:=False;
    SegmActual:=1;
    estado:=0;
    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.LiberaInicializacion;
var
  i:Integer;
begin
  // Detiene el sondeo, cierra puertos y deja el servicio como no inicializado
  Timer1.Enabled:=False;
  if pSerial.Open then begin
    pSerial.Open:=False;
    pSerial.DTR:=False;
    pSerial.RTS:=False;
  end;
  if pSerial2.Open then
    pSerial2.Open:=False;
  for i:=1 to 200 do begin
    TabCmnd[i].SwActivo:=False;
    TabCmnd[i].SwResp:=False;
  end;
  CmndNuevo:=False;
  for i:=1 to 4 do
    LPrecios[i]:=0;
  detenido:=True;
  estado:=-1;
  SetEstadoJSON(estado);
  Timer2.Enabled:=True;
end;

function Togcvdispensarios_wayne2w.ExtraeElemStrEnter(xstr: string;
  ind: word): string;
var i,cont,nc:word;
    ss:string;
begin
  xstr:=xstr+' ';
  cont:=1;ss:='';
  i:=1;nc:=length(xstr);
  while (cont<ind)and(i<nc) do begin
    if (xstr[i]=#13)and(xstr[i+1]=#10) then begin
      inc(i);
      inc(cont);
    end;
    inc(i);
  end;
  while (i<nc) do begin
    if (xstr[i]=#13)and(xstr[i+1]=#10) then
      i:=nc
    else ss:=ss+xstr[i];
    inc(i);
  end;
  result:=limpiastr(ss);
end;

function Togcvdispensarios_wayne2w.NoElemStrEnter(xstr: string): word;
var i,cont,nc:word;
begin
  xstr:=xstr+' ';
  cont:=1;
  i:=1;nc:=length(xstr);
  while (i<nc) do begin
    if (xstr[i]=#13)and(xstr[i+1]=#10) then begin
      inc(i);
      inc(cont);
    end;
    inc(i);
  end;
  result:=cont;
end;

function Togcvdispensarios_wayne2w.MD5(const usuario: string): string;
var
  idmd5:TIdHashMessageDigest5;
  hash:T4x4LongWordRecord;
begin
  idmd5 := TIdHashMessageDigest5.Create;
  hash := idmd5.HashValue(usuario);
  Result := idmd5.AsHex(hash);
  Result := AnsiLowerCase(Result);
  idmd5.Destroy;
end;

function Togcvdispensarios_wayne2w.EjecutaComando(xCmnd: string): integer;
var ind:integer;
begin
  try
    // busca un registro disponible
    ind:=0;
    repeat
      inc(ind);
      if (TabCmnd[ind].SwActivo)and((now-TabCmnd[ind].hora)>tmMinuto) then begin
        TabCmnd[ind].SwActivo:=false;
        TabCmnd[ind].SwResp:=false;
        TabCmnd[ind].SwNuevo:=true;
      end;
    until (not TabCmnd[ind].SwActivo)or(ind>200);
    // Si no lo encuentra se sale
    if ind>200 then begin
      result:=0;
      exit;
    end;
    // envia el comando
    with TabCmnd[ind] do begin
      inc(FolioCmnd);
      if FolioCmnd<=0 then
        FolioCmnd:=1;
      Folio:=FolioCmnd;
      hora:=Now;
      SwActivo:=true;
      Comando:=xCmnd;
      SwResp:=false;
      Respuesta:='';
      TabCmnd[ind].SwNuevo:=true;
      CmndNuevo:=True;
    end;
    Result:=FolioCmnd;
  except
    on e:Exception do begin
      AgregaLog('Error EjecutaComando: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.TransaccionPosCarga(
  msj: string): string;
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos<0 then begin
      Result:='False|Favor de indicar correctamente la posicion de carga|';
      Exit;
    end;

    if xpos>MaxPosCarga then begin
      Result:='False|La posicion de carga no se encuentra registrada|';
      Exit;
    end;

    with TPosCarga[xpos] do
      Result:='True|'+FormatDateTime('yyyy-mm-dd',HoraOcc)+'T'+FormatDateTime('hh:nn',HoraOcc)+'|'+IntToStr(MangActual)+'|'+IntToStr(CombActual)+'|'+
              FormatFloat('0.000',volumen)+'|'+FormatFloat('0.00',precio)+'|'+FormatFloat('0.00',importe)+'|';
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

function Togcvdispensarios_wayne2w.ObtenerEstado: string;
begin
  try
    Result:='True|'+IntToStr(estado)+'|';
  except
    on e:Exception do begin
      AgregaLog('Error ObtenerEstado: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.ResultadoComando(
  xFolio: integer): string;
var i:integer;
begin
  try
    Result:='*';
    for i:=1 to 200 do
      if (TabCmnd[i].folio=xfolio)and(TabCmnd[i].SwResp) then begin
        result:=TabCmnd[i].Respuesta;
        Break;
      end;
  except
    on e:Exception do
      AgregaLog('Excepcion ResultadoComando: '+e.Message);
  end;
end;

procedure Togcvdispensarios_wayne2w.pSerialTriggerAvail(CP: TObject;
  Count: Word);
var i : integer;
begin
  try
    for i:=1 to Count do begin
      sRespuesta:= sRespuesta + pSerial.GetChar;
    end;
    i:= length(sRespuesta);
    if ( ( i>=iBytesEsperados ) ) then //or ( bEndOfText )  or ( bLineFeed ) ) then
       bListo:= true
    else
       newtimer(etTimeOut,MSecs2Ticks(GtwTimeout));
  except
    on e:Exception do begin
      AgregaLog('Error pSerialTriggerAvail: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.pSerialTriggerData(CP: TObject;
  TriggerHandle: Word);
begin
  try
    if ( TriggerHandle=wTriggerEOT ) then
       bEndOfText:= true
    else
       bLineFeed:= true;
  except
    on e:Exception do begin
      AgregaLog('Error pSerialTriggerData: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.LeePrecios(xPosCarga: integer): boolean;
var DataBlock,
    sse,ss,ss1,
    stComando   :string;
    xp,xcomb,xposfis:integer;
    val1,val2:integer;
    xprecio:real;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    for xp:=1 to TPosCarga[xPosCarga].nocomb do begin
      xposfis:=TPosCarga[xPosCarga].TPosx[xp];
      stComando:= char(ControlByte(xPosCarga,7))+#0+char(xposfis-1)+#0+#0;         //   0F 00 00 F2 03
      sse:=StrToHexSep(stComando);
      DataBlock:=EmpacaWayne(stComando);
      if SegmActual=1 then begin
        if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
          sRespuesta := DesempacaWayne(sRespuesta);
          if sRespuesta <> '' then begin
            ss:=StrToHexSep(sRespuesta);
            ss1:=ExtraeElemStrSep(ss,5,' ');
            Val1:=HexToInt(ss1);
            ss1:=ExtraeElemStrSep(ss,4,' ');
            Val2:=HexToInt(ss1);
            xprecio:=256*val1+val2;
            TPosCarga[xPosCarga].TPrecio[xp]:=dividefloat(xprecio,100);
            Esperamiliseg(50);
            if xp=TPosCarga[xPosCarga].nocomb then
              result:=true;
          end;
        end;
      end
      else begin
        if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
          sRespuesta2 := DesempacaWayne(sRespuesta2);
          if sRespuesta2 <> '' then begin
            ss:=StrToHexSep(sRespuesta2);
            ss1:=ExtraeElemStrSep(ss,5,' ');
            Val1:=HexToInt(ss1);
            ss1:=ExtraeElemStrSep(ss,4,' ');
            Val2:=HexToInt(ss1);
            xprecio:=256*val1+val2;
            TPosCarga[xPosCarga].TPrecio[xp]:=dividefloat(xprecio,100);
            Esperamiliseg(50);
            if xp=TPosCarga[xPosCarga].nocomb then
              result:=true;
          end;
        end;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error LeePrecios: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.TransmiteComando1(
  DataBlock: string): boolean;
var ss:string;
    iMaxIntentos,i,
    iNoIntento    :integer;
    bOk           :boolean;
begin
  result:=false;
  try
    Timer1.Enabled:=False;
    try
      iMaxIntentos:=GtwIntentos;
      iBytesEsperados:=13;
      iNoIntento:= 0;
      bOk:=false;
      repeat
         inc(iNoIntento);
         bListo:= false;
         bEndOfText:= false;
         bLineFeed:= false;
         sRespuesta:= '';
         pSerial.FlushInBuffer;
         pSerial.FlushOutBuffer;
         ss:=StrToHexSep(DataBlock);
         AgregaLog('E  '+ss);
         for i:= 1 to length ( DataBlock ) do begin
            pSerial.PutChar(DataBlock[i]);
            repeat
               pSerial.ProcessCommunications;
            until ( pSerial.OutBuffUsed=0 );
         end;
         if ( not bOk ) then begin
            newtimer(etTimeOut,MSecs2Ticks(GtwTimeout));
            repeat
               ServiceThread.ProcessRequests(False);
            until ( ( bListo ) or ( timerexpired(etTimeOut) ) or ( not pSerial.Open ) );
            // StrToHexSep no admite cadenas vacias
            if sRespuesta<>'' then
              AgregaLog('R  ('+IntToStr(length(sRespuesta))+') '+StrToHexSep(sRespuesta))
            else
              AgregaLog('R  (0) Sin respuesta');
            if ( bListo ) then begin
              if length(sRespuesta)=13 then
                bOk:=true;
            end;
            if ( not bOk ) then begin
               if  ( iNoIntento<iMaxIntentos ) then sleep(GtwTiempoCmnd);
            end;
         end;
      until ( ( bOk ) or ( iNoIntento>=iMaxIntentos ) or ( not pSerial.Open ) );
      result:= bOk;
    except
      on e:Exception do begin
        AgregaLog('Error TransmiteComando1: '+e.Message);
        GuardarLog(0);
      end;
    end;
  finally
    // HALT o INITIALIZE pueden llegar mientras se espera respuesta
    Timer1.Enabled:=estado>0;
  end;
end;

function Togcvdispensarios_wayne2w.PosicionRecibida(xPosCarga: integer): boolean;
begin
  Result:=false;
  if not (xPosCarga in [1..32]) then
    Exit;
  if xPosCarga>MaxPosCarga then
    Exit;
  Result:=TPosCarga[xPosCarga].SwRecibida;
end;

// Sondea solo posiciones con comunicacion o cuyo tiempo de reintento ya vencio
function Togcvdispensarios_wayne2w.PuedeSondear(xPosCarga: integer): boolean;
var segReintento:Integer;
begin
  with TPosCarga[xPosCarga] do begin
    if ComunicoAlgunaVez then
      segReintento:=SegReintentoSinCom
    else
      segReintento:=SegReintentoNuncaCom;
    result:=(not SinComunicacion) or
            (SecondsBetween(Now, HoraDesconexion) >= RandomRange(segReintento, segReintento+3));
  end;
end;

function Togcvdispensarios_wayne2w.DameEstatus(
  xPosCarga: integer): integer;
var iStatus,i,xposact : integer;
    StrBin,DataBlock:string;
    chComando:char;
    tbit:array[0..7] of boolean;
begin
  try
    iStatus:= 0;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    chComando:= char(ControlByte(xPosCarga,1));     // Comando 1
    DataBlock:=EmpacaWayne(chComando);
    if SegmActual=1 then begin
      if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
        sRespuesta:=DesempacaWayne(sRespuesta);
        if sRespuesta <> '' then begin
          StrBin:=ByteToBin(ord(sRespuesta[5]));
          for i:=0 to 7 do
            tbit[i]:=(strbin[8-i]='1');
          TPosCarga[xPosCarga].SwTransAbierta:=false;
          if tbit[7] then begin
            iStatus:=2;     // despachando
            TPosCarga[xPosCarga].SwPreset:=false;
            TPosCarga[xPosCarga].SwPreset2:=false;
            if (tbit[0])and(tbit[1])and(tbit[2]) then begin
              if (tposcarga[xposcarga].importe>0.001) and
                 (not TPosCarga[xPosCarga].SwVentaPagada) then begin
                iStatus:=3;        // fin venta
              end
              else if TPosCarga[xPosCarga].SwVentaPagada then begin
                iStatus:=1;        // venta ya confirmada mediante PAYMENT
                // In Use sin pistola: la bomba aun no cierra la transaccion cobrada
                TPosCarga[xPosCarga].SwTransAbierta:=true;
              end
              else begin
                istatus:=9;        // autorizado
              end;
            end
            else begin
              xposact:=0;
              if tbit[0] then
                xposact:=1;
              if tbit[1] then
                inc(xposact,2);
              if tbit[2] then
                inc(xposact,4);
              inc(xposact,1);
              i:=DamePosOrdinal(xPosCarga,xposact);
              if i in [1..4] then
                TPosCarga[xPosCarga].PosActual:=i;
            end;
            if tbit[4] then
              iStatus:=8;  // detenida
          end
          else if tbit[3] then begin
            iStatus:=9;     // autorizado
          end
          else if tbit[4] then begin
            iStatus:=8;     // detenida y ya en fin de venta
            esperamiliseg(50);
            if ReanudaDespacho(xPosCarga) then begin
              iStatus:=3;
            end;
          end
          else if (not tbit[0])or(not tbit[1])or(not tbit[2]) then begin
            iStatus:=5;     // pistola levantada
            i:=0;
            if tbit[0] then i:=1;
            if tbit[1] then i:=i+2;
            if tbit[2] then i:=i+4;
            TPosCarga[xPosCarga].PosMangLev:=DamePosOrdinal(xPosCarga,i+1);
          end
          else begin
            iStatus:=1;    // inactivo
            if (TPosCarga[xPosCarga].SwStatusFV) and
               (not TPosCarga[xPosCarga].SwVentaPagada) then begin
              iStatus:=3;
            end
            else if (TPosCarga[xPosCarga].SwPreset2) then
              iStatus:=9;
          end;
        end;
      end;
    end
    else begin
      if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
        sRespuesta2:=DesempacaWayne(sRespuesta2);
        if sRespuesta2 <> '' then begin
          StrBin:=ByteToBin(ord(sRespuesta2[5]));
          for i:=0 to 7 do
            tbit[i]:=(strbin[8-i]='1');
          TPosCarga[xPosCarga].SwTransAbierta:=false;
          if tbit[7] then begin
            iStatus:=2;     // despachando
            TPosCarga[xPosCarga].SwPreset:=false;
            TPosCarga[xPosCarga].SwPreset2:=false;
            if (tbit[0])and(tbit[1])and(tbit[2]) then begin
              if (tposcarga[xposcarga].importe>0.001) and
                 (not TPosCarga[xPosCarga].SwVentaPagada) then begin
                iStatus:=3;        // fin venta
              end
              else if TPosCarga[xPosCarga].SwVentaPagada then begin
                iStatus:=1;        // venta ya confirmada mediante PAYMENT
                // In Use sin pistola: la bomba aun no cierra la transaccion cobrada
                TPosCarga[xPosCarga].SwTransAbierta:=true;
              end
              else begin
                istatus:=9;        // autorizado
              end;
            end
            else begin
              xposact:=0;
              if tbit[0] then
                xposact:=1;
              if tbit[1] then
                inc(xposact,2);
              if tbit[2] then
                inc(xposact,4);
              inc(xposact,1);
              i:=DamePosOrdinal(xPosCarga,xposact);
              if i in [1..4] then
                TPosCarga[xPosCarga].PosActual:=i;
            end;
            if tbit[4] then
              iStatus:=8;  // detenida
          end
          else if tbit[3] then begin
            iStatus:=9;     // autorizado
          end
          else if tbit[4] then begin
            iStatus:=8;     // detenida y ya en fin de venta
            esperamiliseg(50);
            if ReanudaDespacho(xPosCarga) then begin
              iStatus:=3;
            end;
          end
          else if (not tbit[0])or(not tbit[1])or(not tbit[2]) then begin
            iStatus:=5;     // pistola levantada
            i:=0;
            if tbit[0] then i:=1;
            if tbit[1] then i:=i+2;
            if tbit[2] then i:=i+4;
            TPosCarga[xPosCarga].PosMangLev:=DamePosOrdinal(xPosCarga,i+1);
          end
          else begin
            iStatus:=1;    // inactivo
            if (TPosCarga[xPosCarga].SwStatusFV) and
               (not TPosCarga[xPosCarga].SwVentaPagada) then begin
              iStatus:=3;
            end
            else if (TPosCarga[xPosCarga].SwPreset2) then
              iStatus:=9;
          end;
        end;
      end;
    end;
    result:= iStatus;
  except
    on e:Exception do begin
      AgregaLog('Error DameEstatus: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.ReanudaDespacho(
  xPosCarga: integer): boolean;
var DataBlock,
    stComando :string;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    stComando:= char(ControlByte(xPosCarga,0))+char(9*16+7)+#0+#0+#0;
    DataBlock:=EmpacaWayne(stComando);
    if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
      result:=true;
  except
    on e:Exception do begin
      AgregaLog('Error ReanudaDespacho: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.EstatusDispensarios;
var ss,lin,xestado,xmodo,scmnd:string;
    xpos,xcomb:integer;
begin
  try
    lin:='';xestado:='';xmodo:='';
    for xpos:=1 to MaxPosCarga do with TPosCarga[xpos] do begin
      xmodo:=xmodo+ModoOpera[1];
      if not SwRecibida then
        xestado:=xestado+'0' // Hueco de INITIALIZE: existe, pero no se consulta
      else if not SwDesHabil then begin
        if SwLecturaFinalPendiente then
          xestado:=xestado+'2' // Mantener como cargando hasta recibir la lectura final.
        else begin
          case estatus of
            0:xestado:=xestado+'0'; // Sin Comunicacion
            1:xestado:=xestado+'1'; // Inactivo (Idle)
            2:xestado:=xestado+'2'; // Despachando (In Use)
            3,4:xestado:=xestado+'3';
            5:xestado:=xestado+'5'; // Llamando (Calling) Pistola Levantada
            9:xestado:=xestado+'9'; // Autorizado
            8:xestado:=xestado+'8'; // Detenido (Stoped)
            else
              xestado:=xestado+'0';
          end;
        end;
      end
      else xestado:=xestado+'7'; // Deshabilitado
      xcomb:=TComb[PosActual];//CombustibleEnPosicion(xpos,PosActual);
      CombActual:=xcomb;
      MangActual:=TMang[PosActual];
      ActualizaCampoJSON(xpos,'Combustible',CombActual);
      ActualizaCampoJSON(xpos,'Manguera',MangActual);
      ss:=inttoclavenum(xpos,2)+'/'+inttostr(xcomb);
      ss:=ss+'/'+FormatFloat('###0.###',volumen);
      ss:=ss+'/'+FormatFloat('#0.##',precio);
      ss:=ss+'/'+FormatFloat('####0.##',importe);
      lin:=lin+'#'+ss;
      //end;
    end;
    EstatusActual:=xestado;
    if lin='' then
      lin:=xestado+'#'
    else
      lin:=xestado+lin;
    lin:=lin+'&'+xmodo;
    if EstatusActual<>EstatusAnterior then begin
      AgregaLog('Estatus Disp: '+EstatusActual);
      EstatusAnterior:=EstatusActual;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error EstatusDispensarios: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.DetenerDespacho(
  xPosCarga: integer): boolean;
var DataBlock,
    stComando :string;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    stComando:= char(ControlByte(xPosCarga,0))+char(10*16+7)+#0+#0+#0;
    DataBlock:=EmpacaWayne(stComando);
    if SegmActual=1 then begin
      if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
        result:=true;
    end
    else begin
      if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then
        result:=true;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error DetenerDespacho: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

// Block 0 con Data 1 bit 4 (Set Sale End) o bit 3 (Clear Sale End). Con Sale End
// activo y sin producto seleccionado la bomba termina la transaccion en curso.
function Togcvdispensarios_wayne2w.EnviaSaleEnd(xPosCarga: integer; xActiva: boolean): boolean;
var DataBlock,
    stComando :string;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    if xActiva then
      stComando:= char(ControlByte(xPosCarga,0))+#0+#$10+#0+#0     // 08 00 10 00 00
    else
      stComando:= char(ControlByte(xPosCarga,0))+#0+#$08+#0+#0;    // 08 00 08 00 00
    DataBlock:=EmpacaWayne(stComando);
    if SegmActual=1 then begin
      if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
        result:=true;
    end
    else begin
      if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then
        result:=true;
    end;
  except
    on e:Exception do begin
      result:=false;
      AgregaLog('Error EnviaSaleEnd: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.LeeVolumen(xPosCarga: integer;
  var rLitros: real): boolean;
var DataBlock,sResp:string;
begin
  result:=false;
  DataBlock:=EmpacaWayne(char(ControlByte(xPosCarga,7))+#38+#0+#0+#0);   // 0F 26 00 00 00
  if SegmActual=1 then begin
    if not ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
      Exit;
    sResp:=DesempacaWayne(sRespuesta);
  end
  else begin
    if not ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then
      Exit;
    sResp:=DesempacaWayne(sRespuesta2);
  end;
  if sResp='' then
    Exit;
  rLitros:=dividefloat(ExtraeBCD(StrToHexSep(sResp),3,5),TPoscarga[xPosCarga].DivLitros);
  result:=true;
end;

// Ext 38h: digitos BCD 7 y 8 del importe (Data 1) y del volumen (Data 2) de la venta
function Togcvdispensarios_wayne2w.LeeDigitos78(xPosCarga: integer;
  var xPesos, xLitros: integer): boolean;
var DataBlock,sResp,ss:string;
begin
  result:=false;
  DataBlock:=EmpacaWayne(char(ControlByte(xPosCarga,7))+#56+#0+#0+#0);   // 0F 38 00 00 00
  if SegmActual=1 then begin
    if not ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
      Exit;
    sResp:=DesempacaWayne(sRespuesta);
  end
  else begin
    if not ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then
      Exit;
    sResp:=DesempacaWayne(sRespuesta2);
  end;
  if sResp='' then
    Exit;
  ss:=StrToHexSep(sResp);
  xPesos:=Round(ExtraeBCD(ss,3,3));
  xLitros:=Round(ExtraeBCD(ss,4,4));
  result:=true;
end;

// El importe y el volumen llegan en 6 digitos BCD. Con protocolo extendido la bomba
// da los digitos 7 y 8; si no, las vueltas se deducen del volumen y el precio.
procedure Togcvdispensarios_wayne2w.CorrigeDesbordeImporte(xPosCarga: integer;
  var rLitros, rPrecio, rPesos: real);
var xLitros,xVuelta:real;
    k,xAltoPesos,xAltoLitros:integer;
begin
  if not LeeVolumen(xPosCarga,xLitros) then
    Exit;
  rLitros:=xLitros;
  xVuelta:=dividefloat(1000000,TPoscarga[xPosCarga].DivImporte);
  if ProtocoloExtendido and LeeDigitos78(xPosCarga,xAltoPesos,xAltoLitros) then begin
    rLitros:=rLitros+xAltoLitros*dividefloat(1000000,TPoscarga[xPosCarga].DivLitros);
    k:=xAltoPesos;
  end
  else
    k:=Round(dividefloat(rLitros*rPrecio-rPesos,xVuelta));
  if k>0 then begin
    AgregaLog('Importe desbordado Pos '+inttostr(xPosCarga)+': '+FormatFloat('0.00',rPesos)+
              ' -> '+FormatFloat('0.00',rPesos+k*xVuelta));
    rPesos:=rPesos+k*xVuelta;
  end;
end;

function Togcvdispensarios_wayne2w.DameLecturas(xPosCarga: integer;
  var rLitros, rPrecio, rPesos: real; xFinal: boolean): boolean;
var DataBlock,ss,ss1,
    stComando :string;
    xposact,xposfis:integer;
    val1,val2:integer;
    rLitrosAnt, rPrecioAnt, rPesosAnt, xLimite: real;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    rLitrosAnt:=rLitros;rPrecioAnt:=rPrecio;rPesosAnt:=rPesos;
    xposact:=TPosCarga[xposcarga].PosActual;
    if xposact in [1..4] then
      xposfis:=TPosCarga[xposcarga].TPosx[xposact];
    // leo importe
    stComando:= char(ControlByte(xPosCarga,7))+#42+#0+#0+#0;
    DataBlock:=EmpacaWayne(stComando);
    if SegmActual=1 then begin
      if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
        sRespuesta:=DesempacaWayne(sRespuesta);
        if sRespuesta <> '' then begin
          ss:=StrToHexSep(sRespuesta);
          rPesos:=dividefloat(ExtraeBCD(ss,3,5),TPoscarga[xPosCarga].DivImporte);
          if xposfis in [1..7] then begin
            // leo precio
            stComando:= char(ControlByte(xPosCarga,7))+#0+char(xposfis-1)+#0+#0;         //   0F 00 00 F2 03
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
              sRespuesta:=DesempacaWayne(sRespuesta);
              if sRespuesta <> '' then begin
                ss:=StrToHexSep(sRespuesta);
                ss1:=ExtraeElemStrSep(ss,5,' ');
                Val1:=HexToInt(ss1);
                ss1:=ExtraeElemStrSep(ss,4,' ');
                Val2:=HexToInt(ss1);
                rprecio:=256*val1+val2;
                rprecio:=dividefloat(rprecio,100);
                if TPoscarga[xPosCarga].DivLitros=1000 then
                  rLitros:=ajustafloat(dividefloat(rPesos,rPrecio),3)
                else
                  rLitros:=ajustafloat(dividefloat(rPesos,rPrecio),2);
                // Cerca del limite de 6 digitos, o al cierre, se valida contra el volumen
                xLimite:=0.9*dividefloat(1000000,TPoscarga[xPosCarga].DivImporte);
                if xFinal or (rPesos>=xLimite) or (rPesosAnt>=xLimite) then
                  CorrigeDesbordeImporte(xPosCarga,rLitros,rPrecio,rPesos);
                result:=true;
              end else begin
                AgregaLog('Se evitaron ceros (Trama de precio corrupta)');
                rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
              end;
            end
            else begin
              AgregaLog('Se evitaron ceros');
              rLitros:=rLitrosAnt;
              rPrecio:=rPrecioAnt;
              rPesos:=rPesosAnt;
            end;
          end
          else begin
            // leo volumen
            stComando:= char(ControlByte(xPosCarga,7))+#38+#0+#0+#0;         // 0F 26 00 00 00
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
              sRespuesta:=DesempacaWayne(sRespuesta);
              if sRespuesta <> '' then begin
                ss:=StrToHexSep(sRespuesta);
                rlitros:=dividefloat(ExtraeBCD(ss,3,5),TPoscarga[xPosCarga].DivLitros);
                rPrecio:=ajustafloat(dividefloat(rPesos,rLitros),2);
                result:=true;
              end else begin
                AgregaLog('Se evitaron ceros (Trama de volumen corrupta)');
                rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
              end;
            end
            else begin
              AgregaLog('Se evitaron ceros');
              rLitros:=rLitrosAnt;
              rPrecio:=rPrecioAnt;
              rPesos:=rPesosAnt;
            end;
          end;
        end else begin
          rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
        end;
      end;
    end
    else begin
      if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
        sRespuesta2:=DesempacaWayne(sRespuesta2);
        if sRespuesta2 <> '' then begin
          ss:=StrToHexSep(sRespuesta2);
          rPesos:=dividefloat(ExtraeBCD(ss,3,5),TPoscarga[xPosCarga].DivImporte);
          if xposfis in [1..7] then begin
            // leo precio
            stComando:= char(ControlByte(xPosCarga,7))+#0+char(xposfis-1)+#0+#0;         //   0F 00 00 F2 03
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
              sRespuesta2:=DesempacaWayne(sRespuesta2);
              if sRespuesta2 <> '' then begin
                ss:=StrToHexSep(sRespuesta2);
                ss1:=ExtraeElemStrSep(ss,5,' ');
                Val1:=HexToInt(ss1);
                ss1:=ExtraeElemStrSep(ss,4,' ');
                Val2:=HexToInt(ss1);
                rprecio:=256*val1+val2;
                rprecio:=dividefloat(rprecio,100);
                if TPoscarga[xPosCarga].DivLitros=1000 then
                  rLitros:=ajustafloat(dividefloat(rPesos,rPrecio),3)
                else
                  rLitros:=ajustafloat(dividefloat(rPesos,rPrecio),2);
                // Cerca del limite de 6 digitos, o al cierre, se valida contra el volumen
                xLimite:=0.9*dividefloat(1000000,TPoscarga[xPosCarga].DivImporte);
                if xFinal or (rPesos>=xLimite) or (rPesosAnt>=xLimite) then
                  CorrigeDesbordeImporte(xPosCarga,rLitros,rPrecio,rPesos);
                result:=true;
              end else begin
                AgregaLog('Se evitaron ceros (Trama de precio corrupta)');
                rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
              end;
            end
            else begin
              AgregaLog('Se evitaron ceros');
              rLitros:=rLitrosAnt;
              rPrecio:=rPrecioAnt;
              rPesos:=rPesosAnt;
            end;
          end
          else begin
            // leo volumen
            stComando:= char(ControlByte(xPosCarga,7))+#38+#0+#0+#0;         // 0F 26 00 00 00
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
              sRespuesta2:=DesempacaWayne(sRespuesta2);
              if sRespuesta2 <> '' then begin
                ss:=StrToHexSep(sRespuesta2);
                rlitros:=dividefloat(ExtraeBCD(ss,3,5),TPoscarga[xPosCarga].DivLitros);
                rPrecio:=ajustafloat(dividefloat(rPesos,rLitros),2);
                result:=true;
              end else begin
                AgregaLog('Se evitaron ceros (Trama de volumen corrupta)');
                rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
              end;
            end
            else begin
              AgregaLog('Se evitaron ceros');
              rLitros:=rLitrosAnt;
              rPrecio:=rPrecioAnt;
              rPesos:=rPesosAnt;
            end;
          end;
        end else begin
           rLitros:=rLitrosAnt; rPrecio:=rPrecioAnt; rPesos:=rPesosAnt;
        end;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error DameLecturas: '+e.Message);
      GuardarLog(0);
      rLitros:=0;rPesos:=0;rPrecio:=0;xposfis:=0;
    end;
  end;
end;

function Togcvdispensarios_wayne2w.DameTotal(xPosCarga, xPos: integer;
  var rTotalLitros: real): boolean;
var DataBlock,ss,
    stComando :string;
    val1,val2,val3:real;
    chmang:char;
    xposfis:integer;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    rTotalLitros:=0;
    if xpos in [1..4] then begin
      xposfis:=TPosCarga[xposcarga].TPosx[xpos];
      chmang:=char(47+xposfis);
      // leo parte 1
      stComando:= char(ControlByte(xPosCarga,7))+#4+chmang+#0+#0;
      DataBlock:=EmpacaWayne(stComando);
      if SegmActual=1 then begin
        if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
          sRespuesta := DesempacaWayne(sRespuesta);
          if sRespuesta <> '' then begin
            ss:=StrToHexSep(sRespuesta);
            val1:=ExtraeBCD(ss,4,5);
            // leo parte2
            stComando:= char(ControlByte(xPosCarga,7))+#2+chmang+#0+#0;
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
              sRespuesta := DesempacaWayne(sRespuesta);
              if sRespuesta <> '' then begin
                ss:=StrToHexSep(sRespuesta);
                val2:=ExtraeBCD(ss,4,5);
                // leo parte3
                stComando:= char(ControlByte(xPosCarga,7))+#22+chmang+#0+#0;
                DataBlock:=EmpacaWayne(stComando);
                if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
                  sRespuesta := DesempacaWayne(sRespuesta);
                  if sRespuesta <> '' then begin
                    ss:=StrToHexSep(sRespuesta);
                    val3:=ExtraeBCD(ss,4,5);
                    rTotalLitros:=(val1+val2*10000+val3*10000*10000)/100;
                    result:=true;
                  end;
                end;
              end;
            end;
          end;
        end;
      end
      else begin
        if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
          sRespuesta2 := DesempacaWayne(sRespuesta2);
          if sRespuesta2 <> '' then begin
            ss:=StrToHexSep(sRespuesta2);
            val1:=ExtraeBCD(ss,4,5);
            // leo parte2
            stComando:= char(ControlByte(xPosCarga,7))+#2+chmang+#0+#0;
            DataBlock:=EmpacaWayne(stComando);
            if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
              sRespuesta2 := DesempacaWayne(sRespuesta2);
              if sRespuesta2 <> '' then begin
                ss:=StrToHexSep(sRespuesta2);
                val2:=ExtraeBCD(ss,4,5);
                // leo parte3
                stComando:= char(ControlByte(xPosCarga,7))+#22+chmang+#0+#0;
                DataBlock:=EmpacaWayne(stComando);
                if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
                  sRespuesta2 := DesempacaWayne(sRespuesta2);
                  if sRespuesta2 <> '' then begin
                    ss:=StrToHexSep(sRespuesta2);
                    val3:=ExtraeBCD(ss,4,5);
                    rTotalLitros:=(val1+val2*10000+val3*10000*10000)/100;
                    result:=true;
                  end;
                end;
              end;
            end;
          end;
        end;
      end;
      if rTotalLitros<=0 then
        rTotalLitros:=0.001
    end;
  except
    on e:Exception do begin
      AgregaLog('Error DameTotal: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.Autoriza(xPosCarga: integer): boolean;
var DataBlock,
    stComando :string;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    stComando:= char(ControlByte(xPosCarga,0))+char(8*16+15)+char(0)+#0+#0;         // 08 8F 00 00 00
    DataBlock:=EmpacaWayne(stComando);
    if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
      result:=true;
  except
    on e:Exception do begin
      AgregaLog('Error Autoriza: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.AutorizaPm(xPosCarga,
  xPm: integer): boolean;
var DataBlock,
    stComando :string;
    xposfis:integer;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    if xpm in [0..4] then begin
      if xpm=0 then
        xposfis:=15
      else
        xposfis:=TPosCarga[xposcarga].TPosx[xpm];
      stComando:= char(ControlByte(xPosCarga,0))+char(128+8+xposfis-1)+char(0)+#0+#0;         // 08 8F 00 00 00
      DataBlock:=EmpacaWayne(stComando);
      if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
        result:=true;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error Autoriza: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.EnviaPresetPesosBomba(xPosCarga,
  xTipoPreset: integer; xValor: real): boolean;
var DataBlock,
    stComando :string;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    if xTipoPreset=0 then begin  // Venta libre: no se prefija
      result:=true;
      Exit;
    end;
    PonPuertoPos(xPosCarga);
    if xTipoPreset=1 then begin  // Pesos: Ext 39h binario de 7 digitos o Ext 21h BCD de 6
      if ProtocoloExtendido then
        stComando:= char(ControlByte(xPosCarga,7))+#57+ConvierteBinario(xValor*WtwDivImporte,3)
      else
        stComando:= char(ControlByte(xPosCarga,7))+#33+ConvierteBCD(xValor*WtwDivImporte,6);
      DataBlock:=EmpacaWayne(stComando);
      if SegmActual=1 then begin
        if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
          result:=true;
      end
      else begin
        if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then
          result:=true;
      end;
    end
    else if xTipoPreset=2 then begin  // Litros: Ext 3Bh binario de 7 digitos o Ext 23h BCD de 6
      if ProtocoloExtendido then
        stComando:= char(ControlByte(xPosCarga,7))+#59+ConvierteBinario(xValor*WtwDivLitros,3)
      else
        stComando:= char(ControlByte(xPosCarga,7))+#35+ConvierteBCD(xValor*WtwDivLitros,6);
      DataBlock:=EmpacaWayne(stComando);
      if SegmActual=1 then begin
        if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then
          result:=true;
      end
      else begin
        if ( ( TransmiteComando2(DataBlock) ) and ( length(srespuesta2)=13 ) ) then
          result:=true;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error EnviaPresetPesosBomba: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.ProcesaComandos;
var ss,rsp,scmnd,precios,cantidadPreset :string;
    xcmnd,xpos,xcomb,
    xp,xfolio,i,xtipopre      :integer;
    ximporte,xlitros,nprec,xlitrosconv,xvalorpre  :real;
    swventalibre :boolean;
begin
  try
    CmndNuevo:=False;
    // Checa Comandos
    for xcmnd:=1 to 200 do begin
      if (TabCmnd[xcmnd].SwActivo)and(not TabCmnd[xcmnd].SwResp) then begin
        SwAplicaCmnd:=true;
        scmnd:=TabCmnd[xcmnd].Comando;
        ss:=ExtraeElemStrSep(scmnd,1,' ');
        AgregaLog(scmnd);
        // ORDENA CARGA DE COMBUSTIBLE
        if ss='OCC' then begin
          xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' '),0);
          rsp:='OK';
          if (xpos in [1..MaxPosCarga]) then begin
            if (TPosCarga[xpos].estatus in [1,5]) and (not TPosCarga[xpos].SwTransAbierta) then begin
              try
                cantidadPreset:=ExtraeElemStrSep(TabCmnd[xcmnd].Comando,3,' ');
                xImporte:=StrToFLoat(cantidadPreset);
                i:=Pos('.',cantidadPreset);
                if (i>0)and(Length(cantidadPreset)-i=5) then begin
                  cantidadPreset:=Copy(cantidadPreset,1,i+2);
                  xImporte:=StrToFLoat(cantidadPreset);
                end;
                rsp:=ValidaCifra(xImporte,EnterosPresetPesos,2);
                xlitrosconv:=0;
                swventalibre:=false;
                if rsp='Valor excede maximo permitido' then
                  rsp:=ConvierteImporteALitros(xpos,StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,4,' '),0),xImporte,xlitrosconv);
                if rsp='OK' then
                  if (xImporte<=0) then begin
                    swventalibre:=true;
                    xImporte:=9999;
                  end;
                TPosCarga[xpos].MontoPreset:='$ '+FormatoMoneda(xImporte);
              except
                rsp:='Error en Importe';
              end;
              if rsp='OK' then begin
                if rsp='OK' then begin
                  if (TPosCarga[xpos].estatus in [1,5,9]) then begin
                    ss:=ExtraeElemStrSep(TabCmnd[xcmnd].Comando,4,' ');
                    xcomb:=StrToIntDef(ss,0);
                    xp:=PosicionDeCombustible(xpos,xcomb);
                    TPosCarga[xpos].Esperafinventa:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,5,' '),0);
                    // Preset Pesos
                    if SwModoEmulacion then begin
                      // Emulacion: configurar preset sin puerto serial
                      TPosCarga[xpos].HoraOcc:=now;
                      TPosCarga[xpos].SwPreset:=true;
                      TPosCarga[xpos].SwPreset2:=true;
                      TPosCarga[xpos].PosPreset:=xp;
                      TPosCarga[xpos].TipoPreset:=1;
                      TPosCarga[xpos].ValorPreset:=ximporte;
                      TPosCarga[xpos].Estatus:=9;
                      EmuPos[xpos].PresetMonto:=ximporte;
                      EmuPos[xpos].PresetTipo:=1;
                      EmuPos[xpos].VentaFicticia:=False;
                      EmuPos[xpos].HoraProxVenta:=0;
                      { Si combustible=0, usar el primero de la posicion }
                      if xp > 0 then begin
                        EmuPos[xpos].CombVenta:=xcomb;
                        EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, xcomb);
                      end
                      else if TPosCarga[xpos].NoComb > 0 then begin
                        EmuPos[xpos].CombVenta:=TPosCarga[xpos].TComb[1];
                        if (TPosCarga[xpos].TComb[1] in [1..4]) then
                          EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, TPosCarga[xpos].TComb[1])
                        else
                          EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, EmuPos[xpos].CombVenta);
                      end
                      else begin
                        EmuPos[xpos].CombVenta:=1;
                        EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, 1);
                      end;
                      EmuPos[xpos].FlujoLps:=0.35 + Random * 0.15;
                      EmuPos[xpos].HoraTransic:=Now;
                      EmuPos[xpos].HoraUltTick:=Now;
                      { Establecer posicion activa para totalizadores }
                      if xp > 0 then
                        TPosCarga[xpos].PosActual:=xp
                      else if TPosCarga[xpos].NoComb > 0 then
                        TPosCarga[xpos].PosActual:=1
                      else
                        TPosCarga[xpos].PosActual:=1;
                      ActualizaCampoJSON(xpos,'Estatus',9);
                      ActualizaCampoJSON(xpos,'Combustible',EmuPos[xpos].CombVenta);
                      AgregaLog('EMU OCC Pos '+IntToStr(xpos)+
                        ' $'+FormatFloat('0.00',ximporte)+
                        ' Comb:'+IntToStr(EmuPos[xpos].CombVenta)+
                        ' Precio:'+FormatFloat('0.00',EmuPos[xpos].PrecioVenta));
                    end
                    else begin
                      // Importe mayor al maximo de preset: se prefija su equivalente en litros
                      if xlitrosconv>0 then begin
                        xtipopre:=2;
                        xvalorpre:=xlitrosconv;
                      end
                      // Importe 0: venta libre, se autoriza sin prefijar
                      else if swventalibre then begin
                        xtipopre:=0;
                        xvalorpre:=0;
                      end
                      else begin
                        xtipopre:=1;
                        xvalorpre:=ximporte;
                      end;
                      EsperaMiliseg(50);
                      if EnviaPresetPesosBomba(xpos,xtipopre,xvalorpre) then begin
                        TPosCarga[xpos].HoraOcc:=now;
                        TPosCarga[xpos].SwPreset:=true;
                        TPosCarga[xpos].PresetBloqLog:=false;
                        TPosCarga[xpos].SwPreset2:=true;
                        TPosCarga[xpos].PosPreset:=xp;
                        TPosCarga[xpos].TipoPreset:=xtipopre;
                        TPosCarga[xpos].ValorPreset:=xvalorpre;
                      end
                      else rsp:='No se pudo prefijar';
                    end;
                    // Fin
                  end
                  else rsp:='Posicion de Carga no Disponible';
                end;
              end;
            end
            else begin
              if TPosCarga[xpos].SwTransAbierta then
                AgregaLog('Preset no enviado Pos: '+IntToStr(xpos)+' - TransAbierta=True');
              rsp:='Posicion de Carga no Disponible';
            end;
          end
          else rsp:='Posicion de Carga no Existe';
        end
        else if ss='OCL' then begin
          xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' '),0);
          rsp:='OK';
          if (xpos in [1..MaxPosCarga]) then begin
            if (TPosCarga[xpos].estatus in [1,5]) and (not TPosCarga[xpos].SwTransAbierta) then begin
              try
                cantidadPreset:=ExtraeElemStrSep(TabCmnd[xcmnd].Comando,3,' ');
                xLitros:=StrToFLoat(cantidadPreset);
                i:=Pos('.',cantidadPreset);
                if (i>0)and(Length(cantidadPreset)-i=5) then begin
                  cantidadPreset:=Copy(cantidadPreset,1,i+2);
                  xLitros:=StrToFLoat(cantidadPreset);
                end;
                rsp:=ValidaCifra(xLitros,EnterosPresetLitros,2);
                if rsp='OK' then
                  if (xLitros<0.10) then
                    xLitros:=999;
                TPosCarga[xpos].MontoPreset:=FormatoMoneda(xLitros)+' lts';
              except
                rsp:='Error en Litros';
              end;
              if rsp='OK' then begin
                if rsp='OK' then begin
                  if (TPosCarga[xpos].estatus in [1,5,9]) then begin
                    ss:=ExtraeElemStrSep(TabCmnd[xcmnd].Comando,4,' ');
                    xcomb:=StrToIntDef(ss,0);
                    xp:=PosicionDeCombustible(xpos,xcomb);
                    TPosCarga[xpos].Esperafinventa:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,5,' '),0);
                    // Preset Litros
                    if SwModoEmulacion then begin
                      // Emulacion: configurar preset sin puerto serial
                      TPosCarga[xpos].HoraOcc:=now;
                      TPosCarga[xpos].SwPreset:=true;
                      TPosCarga[xpos].SwPreset2:=true;
                      TPosCarga[xpos].PosPreset:=xp;
                      TPosCarga[xpos].TipoPreset:=2;
                      TPosCarga[xpos].ValorPreset:=xlitros;
                      TPosCarga[xpos].Estatus:=9;
                      EmuPos[xpos].PresetMonto:=xlitros;
                      EmuPos[xpos].PresetTipo:=2;
                      EmuPos[xpos].VentaFicticia:=False;
                      EmuPos[xpos].HoraProxVenta:=0;
                      { Si combustible=0, usar el primero de la posicion }
                      if xp > 0 then begin
                        EmuPos[xpos].CombVenta:=xcomb;
                        EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, xcomb);
                      end
                      else if TPosCarga[xpos].NoComb > 0 then begin
                        EmuPos[xpos].CombVenta:=TPosCarga[xpos].TComb[1];
                        if (TPosCarga[xpos].TComb[1] in [1..4]) then
                          EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, TPosCarga[xpos].TComb[1])
                        else
                          EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, EmuPos[xpos].CombVenta);
                      end
                      else begin
                        EmuPos[xpos].CombVenta:=1;
                        EmuPos[xpos].PrecioVenta:=EmuPrecioVenta(xpos, 1);
                      end;
                      EmuPos[xpos].FlujoLps:=0.35 + Random * 0.15;
                      EmuPos[xpos].HoraTransic:=Now;
                      EmuPos[xpos].HoraUltTick:=Now;
                      { Establecer posicion activa para totalizadores }
                      if xp > 0 then
                        TPosCarga[xpos].PosActual:=xp
                      else if TPosCarga[xpos].NoComb > 0 then
                        TPosCarga[xpos].PosActual:=1
                      else
                        TPosCarga[xpos].PosActual:=1;
                      ActualizaCampoJSON(xpos,'Estatus',9);
                      ActualizaCampoJSON(xpos,'Combustible',EmuPos[xpos].CombVenta);
                      AgregaLog('EMU OCL Pos '+IntToStr(xpos)+
                        ' '+FormatFloat('0.000',xlitros)+' lts'+
                        ' Comb:'+IntToStr(EmuPos[xpos].CombVenta)+
                        ' Precio:'+FormatFloat('0.00',EmuPos[xpos].PrecioVenta));
                    end
                    else begin
                      EsperaMiliseg(50);
                      if EnviaPresetPesosBomba(xpos,1,xlitros) then begin
                        TPosCarga[xpos].HoraOcc:=now;
                        TPosCarga[xpos].SwPreset:=true;
                        TPosCarga[xpos].PresetBloqLog:=false;
                        TPosCarga[xpos].SwPreset2:=true;
                        TPosCarga[xpos].PosPreset:=xp;
                        TPosCarga[xpos].TipoPreset:=2;
                        TPosCarga[xpos].ValorPreset:=xlitros;
                      end
                      else rsp:='No se pudo prefijar';
                    end;
                    // Fin
                  end
                  else rsp:='Posicion de Carga no Disponible';
                end;
              end;
            end
            else begin
              if TPosCarga[xpos].SwTransAbierta then
                AgregaLog('Preset no enviado Pos: '+IntToStr(xpos)+' - TransAbierta=True');
              rsp:='Posicion de Carga no Disponible';
            end;
          end
          else rsp:='Posicion de Carga no Existe';    
        end
        // ORDENA FIN DE VENTA
        else if ss='FINV' then begin
          xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' '),0);
          rsp:='OK';
          if (xpos in [1..MaxPosCarga]) then begin
            if SwModoEmulacion then begin
              // Emulacion: transicionar a inactivo
              if (TPosCarga[xpos].Estatus in [3,4]) then begin
                TPosCarga[xpos].Estatus:=1;
                TPosCarga[xpos].swcargando:=false;
                TPosCarga[xpos].EsperaFinVenta:=0;
                TPosCarga[xpos].SwLecturaFinalPendiente:=false;
                TPosCarga[xpos].SwPreset:=false;
                TPosCarga[xpos].SwPreset2:=false;
                EmuPos[xpos].PresetMonto:=0;
                EmuPos[xpos].PresetTipo:=0;
                EmuPos[xpos].VentaFicticia:=False;
                if UpperCase(Trim(TPosCarga[xpos].ModoOpera)) <> 'PREPAGO' then
                  EmuProgramaProxVenta(xpos, False);
                ActualizaCampoJSON(xpos,'Estatus',1);
                AgregaLog('EMU FINV Pos '+IntToStr(xpos)+': Fin de Venta -> Inactivo');
              end
              else
                rsp:='Posicion aun no esta en fin de venta';
            end
            else begin
              if (TPosCarga[xpos].Estatus in [3,4]) then begin // EOT
                if TPosCarga[xpos].SwLecturaFinalPendiente then
                  rsp:='Posicion aun tiene lectura final pendiente'
                else begin
                  // PAYMENT confirma la venta reportada. Sin esta marca, el
                  // mismo estatus fisico y el importe conservado vuelven a
                  // clasificarla como fin de venta en el siguiente sondeo.
                  // (portado desde version X)
                  with TPosCarga[xpos] do begin
                    EsperaFinVenta:=0;
                    SwCargando:=false;
                    SwLeeVenta:=false;
                    SwStatusFV:=false;
                    SwVentaPagada:=true;
                    Estatus:=1;
                  end;
                  ActualizaCampoJSON(xpos,'Estatus',1);
                end;
              end
              else  // EOT
                rsp:='Posicion aun no esta en fin de venta';
            end;
          end
          else rsp:='Posicion de Carga no Existe';

        end
        // ORDENA ESPERA FIN DE VENTA
        else if ss='EFV' then begin
          xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' '),0);
          rsp:='OK';
          if (xpos in [1..MaxPosCarga]) then
            if (TPosCarga[xpos].Estatus in [2,9]) then
              TPosCarga[xpos].Esperafinventa:=1
            else rsp:='Posicion debe estar Autorizada o Despachando'
          else rsp:='Posicion de Carga no Existe';
        end
        // CMND: DESAUTORIZA VENTA DE COMBUSTIBLE
        else if (ss='DVC')or(ss='PARAR') then begin
          rsp:='OK';
          xpos:=strtointdef(ExtraeElemStrSep(scmnd,2,' '),0);
          if xpos in [1..MaxPosCarga] then begin
            if SwModoEmulacion then begin
              // Emulacion: cambiar estatus directamente
              if (TPosCarga[xpos].estatus=2) then begin
                TPosCarga[xpos].Estatus:=8; // Detenida
                ActualizaCampoJSON(xpos,'Estatus',8);
                AgregaLog('EMU DVC Pos '+IntToStr(xpos)+': Despachando -> Detenida');
              end
              else if (TPosCarga[xpos].estatus=9) then begin
                TPosCarga[xpos].Estatus:=1; // Cancelar autorizacion
                TPosCarga[xpos].SwPreset:=false;
                TPosCarga[xpos].SwPreset2:=false;
                EmuPos[xpos].PresetMonto:=0;
                EmuPos[xpos].PresetTipo:=0;
                EmuPos[xpos].VentaFicticia:=False;
                if UpperCase(Trim(TPosCarga[xpos].ModoOpera)) <> 'PREPAGO' then
                  EmuProgramaProxVenta(xpos, False);
                ActualizaCampoJSON(xpos,'Estatus',1);
                AgregaLog('EMU DVC Pos '+IntToStr(xpos)+': Autorizada -> Inactivo');
              end;
            end
            else begin
              if (TPosCarga[xpos].estatus=2) then begin // despachando
                if DetenerDespacho(xpos) then begin
                end;
              end
              else if (TPosCarga[xpos].estatus=9) then begin // autorizado
                if EnviaPresetPesosBomba(xpos,1,9999.99) then begin
                  TPosCarga[xpos].SwPreset:=false;
                  TPosCarga[xpos].SwVigilaPreset:=false;
                  TPosCarga[xpos].SwPreset2:=false;
                end;
              end;
            end;
          end;
        end
        // CMND: REANUDAR DESPACHO (emulacion)
        else if (ss='REANUDAR') then begin
          rsp:='OK';
          xpos:=strtointdef(ExtraeElemStrSep(scmnd,2,' '),0);
          if (xpos in [1..MaxPosCarga]) then begin
            if SwModoEmulacion then begin
              if (TPosCarga[xpos].estatus=8) then begin
                TPosCarga[xpos].Estatus:=2;
                EmuPos[xpos].HoraUltTick:=Now;
                EmuPos[xpos].HoraTransic:=Now;
                ActualizaCampoJSON(xpos,'Estatus',2);
                AgregaLog('EMU REANUDAR Pos '+IntToStr(xpos)+': Detenida -> Despachando');
              end;
            end
            else begin
              if (TPosCarga[xpos].estatus=8) then
                ReanudaDespacho(xpos);
            end;
          end;
        end
        else if (ss='TOTAL') then begin
          xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' '),0);
          rsp:='OK';
          with TPosCarga[xpos] do begin
            SwAplicaCmnd:=False;
            if TabCmnd[xcmnd].SwNuevo then begin
              // Una solicitud nueva dispone de tres intentos completos. Si ya
              // habia una lectura en curso, no reinicia el contador: varias
              // solicitudes TOTAL simultaneas comparten la misma lectura.
              if not SwLeeTotales[PosActual] then
                ReintentosTotal[PosActual]:=0;
              SwLeeTotales[PosActual]:=True;
              TabCmnd[xcmnd].SwNuevo:=false;
            end
            else begin
              if not LeeTotalPosCiclo(xpos,MangCiclo) then begin
                rsp:='OK'+FormatFloat('0.000',ToTalLitros[1])+'|'+FormatoMoneda(ToTalLitros[1]*LPrecios[TComb[1]])+'|'+
                                FormatFloat('0.000',ToTalLitros[2])+'|'+FormatoMoneda(ToTalLitros[2]*LPrecios[TComb[2]])+'|'+
                                FormatFloat('0.000',ToTalLitros[3])+'|'+FormatoMoneda(ToTalLitros[3]*LPrecios[TComb[3]]);
                SwAplicaCmnd:=True;
              end;
            end;
          end;
        end
        else if (ss='CPREC') then begin
          precios:=ExtraeElemStrSep(TabCmnd[xcmnd].Comando,2,' ');
          for xpos:=1 to MaxPosCarga do with TPosCarga[xpos] do begin
            for i:=1 to NoElemStrSep(precios,'|') do begin
              nprec:=StrToFloatDef(ExtraeElemStrSep(precios,i,'|'),-1);
              for xp:=1 to NoComb do if (i=TComb[xp]) and (nprec>0) then
                TNuevoPrec[xp]:=nprec;
            end;
            TCambioPrecN1:=true;
          end;
        end
        else rsp:='Comando no Soportado o no Existe';
        TabCmnd[xcmnd].SwNuevo:=false;
        if SwAplicaCmnd then begin
          if rsp='' then
            rsp:='OK';
          TabCmnd[xcmnd].SwResp:=true;
          TabCmnd[xcmnd].Respuesta:=rsp;
          AgregaLog(LlenaStr(TabCmnd[xcmnd].Comando,'I',40,' ')+' Respuesta: '+TabCmnd[xcmnd].Respuesta);
        end;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error ProcesaComandos: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.ValidaCifra(xvalor: real; xenteros,
  xdecimales: byte): string;
var xmax,xaux:real;
    i:integer;
begin
  try
    if xvalor<-0.0001 then begin
      result:='Valor negativo no permitido';
      exit;
    end;
    xmax:=1;
    for i:=1 to xenteros do
      xmax:=xmax*10;
    if xvalor>(xmax-0.0000000001) then begin
      result:='Valor excede maximo permitido';
      exit;
    end;
    xaux:=AjustaFloat(xvalor,xdecimales);
    if abs(xaux-xvalor)>0.000000001 then begin
      if xdecimales=0 then
        result:='Solo se permiten valores enteros'
      else
        result:='Numero de decimales excede maximo permitido';
      exit;
    end;
    result:='OK';
  except
    on e:Exception do begin
      AgregaLog('Error ValidaCifra: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

// Un importe mayor al maximo de preset se prefija en litros (cuyo maximo es
// EnterosPresetLitros); se calcula el equivalente con el precio leido del
// dispensario, truncado a 2 decimales para no despachar mas del importe solicitado.
function Togcvdispensarios_wayne2w.ConvierteImporteALitros(xpos, xcomb: integer;
  ximporte: real; var xlitros: real): string;
var xp:integer;
    xprecio:real;
begin
  xlitros:=0;
  result:='Importe excede maximo de preset ('+FormatFloat('0.00',IntPower(10,EnterosPresetPesos)-0.01)+')';
  try
    xp:=PosicionDeCombustible(xpos,xcomb);
    if not (xp in [1..TPosCarga[xpos].NoComb]) then begin
      result:=result+', no se indico combustible para convertir a litros';
      exit;
    end;
    xprecio:=TPosCarga[xpos].TPrecio[xp];
    if xprecio<=0 then begin
      result:=result+', no se conoce el precio para convertir a litros';
      exit;
    end;
    xlitros:=Trunc(ximporte*100/xprecio+0.000001)/100;
    if (ValidaCifra(xlitros,EnterosPresetLitros,2)<>'OK') or (xlitros<0.10) then begin
      result:=result+' y su equivalente '+FormatFloat('0.00',xlitros)+' lts excede '+
              FormatFloat('0.00',IntPower(10,EnterosPresetLitros)-0.01);
      xlitros:=0;
      exit;
    end;
    AgregaLog('Preset Pos '+IntToStr(xpos)+': importe '+FormatFloat('0.00',ximporte)+
              ' convertido a '+FormatFloat('0.00',xlitros)+' lts (precio '+FormatFloat('0.00',xprecio)+')');
    result:='OK';
  except
    on e:Exception do begin
      xlitros:=0;
      AgregaLog('Error ConvierteImporteALitros: '+e.Message);
    end;
  end;
end;

// Conserva el preset con el que se autorizo la venta, si DetenerPresetExcedido
// esta activo; los presets de tanque lleno (9999 pesos o 999 litros) no se vigilan.
procedure Togcvdispensarios_wayne2w.IniciaVigilanciaPreset(xPosCarga: integer);
begin
  with TPosCarga[xPosCarga] do begin
    SwVigilaPreset:=DetenerPresetExcedido and
                    (((TipoPreset=1) and (ValorPreset>0) and (ValorPreset<>9999)) or
                     ((TipoPreset=2) and (ValorPreset>0) and (ValorPreset<>999)));
    TipoPresetVenta:=TipoPreset;
    ValorPresetVenta:=ValorPreset;
  end;
end;

// Detiene el despacho si la venta en curso rebasa el preset. Los litros se
// confirman con el volumen leido del dispensario; mientras siga despachando
// se reintenta en cada lectura.
procedure Togcvdispensarios_wayne2w.VigilaPresetExcedido(xPosCarga: integer);
var xLitros,xVenta:real;
    xUnidad:string;
begin
  try
    with TPosCarga[xPosCarga] do begin
      if (not SwVigilaPreset) or (Estatus<>2) then
        Exit;
      if TipoPresetVenta=1 then begin
        if Importe<=ValorPresetVenta+ToleranciaPresetPesos then
          Exit;
        xVenta:=Importe;
        xUnidad:=' pesos';
      end
      else begin
        if Volumen<=ValorPresetVenta+ToleranciaPresetLitros then
          Exit;
        if (not LeeVolumen(xPosCarga,xLitros)) or (xLitros<=ValorPresetVenta+ToleranciaPresetLitros) then
          Exit;
        xVenta:=xLitros;
        xUnidad:=' lts';
      end;
      AgregaLog('Preset excedido Pos '+IntToStr(xPosCarga)+': preset '+FormatFloat('0.00',ValorPresetVenta)+xUnidad+
                ', venta '+FormatFloat('0.00',xVenta)+xUnidad+'; se detiene el despacho');
      if DetenerDespacho(xPosCarga) then
        AgregaLog('Despacho detenido por preset excedido Pos '+IntToStr(xPosCarga))
      else
        AgregaLog('No se pudo detener el despacho por preset excedido Pos '+IntToStr(xPosCarga));
    end;
  except
    on e:Exception do
      AgregaLog('Error VigilaPresetExcedido: '+e.Message);
  end;
end;

function Togcvdispensarios_wayne2w.PosicionDeCombustible(xpos,
  xcomb: integer): integer;
var i:integer;
begin
  try
    with TPosCarga[xpos] do begin
      result:=0;
      if xcomb>0 then begin
        for i:=1 to NoComb do begin
          if TComb[i]=xcomb then
            result:=i;
        end;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error PosicionDeCombustible: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.CambiaPrecios(
  xPosCarga: integer): boolean;
var DataBlock,
    stComando   :string;
    xp,xposfis:integer;
    val1,val2:integer;
    xprecio:integer;
begin
  try
    result:=false;
    if not PosicionRecibida(xPosCarga) then
      Exit;
    PonPuertoPos(xPosCarga);
    for xp:=1 to TPosCarga[xPosCarga].nocomb do begin
      xposfis:=TPosCarga[xPosCarga].TPosx[xp];
      xprecio:=Trunc(TPosCarga[xPosCarga].TNuevoPrec[xp]*100+0.01);
      val1:=(xprecio)div(256);
      val2:=(xprecio)mod(256);
      stComando:= char(ControlByte(xPosCarga,7))+#1+char(xposfis-1)+char(val2)+char(val1);
      DataBlock:=EmpacaWayne(stComando);
      if SegmActual=1 then begin
        if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
          Esperamiliseg(50);
          stComando:= char(ControlByte(xPosCarga,7))+#1+char(16+xposfis-1)+char(val2)+char(val1);
          DataBlock:=EmpacaWayne(stComando);
          if ( ( TransmiteComando1(DataBlock) ) and ( length(sRespuesta)=13 ) ) then begin
            Esperamiliseg(50);
            if xp=TPosCarga[xPosCarga].nocomb then
              result:=true;
          end
          else exit;
        end
        else exit;
      end
      else begin
        if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
          Esperamiliseg(50);
          stComando:= char(ControlByte(xPosCarga,7))+#1+char(16+xposfis-1)+char(val2)+char(val1);
          DataBlock:=EmpacaWayne(stComando);
          if ( ( TransmiteComando2(DataBlock) ) and ( length(sRespuesta2)=13 ) ) then begin
            Esperamiliseg(50);
            if xp=TPosCarga[xPosCarga].nocomb then
              result:=true;
          end
          else exit;
        end
        else exit;
      end;
    end;
  except
    on e:Exception do begin
      AgregaLog('Error CambiaPrecios: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.Timer1Timer(Sender: TObject);
label L01;
var xvolumen,n1,n2,n3:real;
    xcomb,xpos,xp,xgrade,i,j:integer;
    xtotallitros:real;
    msgTotalError:string; // portado desde version X
begin
  try
    try
      if SecondsBetween(Now,horaAct)>=2 then begin
        conectado:=False;
        ClientSocket1.Active:=False;
        Timer1.Enabled:=False;
        Timer2.Enabled:=True;
      end;

      Inc(xTurnoSocket);
      if xTurnoSocket>3 then
        xTurnoSocket:=1;

      if (minutosLog>0) and (MinutesBetween(Now,horaLog)>=minutosLog) then begin
        horaLog:=Now;
        GuardarLog(0);
      end;

      { === MODO EMULACION === }
      if SwModoEmulacion then begin
        if CmndNuevo then
          ProcesaComandos;
        AvanzaEmulacion;
        EstatusDispensarios;
      end
      else begin
      { === MODO NORMAL (serial) === }
      if CmndNuevo then
        ProcesaComandos;
      if ContadorAlarma>=10 then begin
        if ContadorAlarma=10 then
          AgregaLog('Desconexion de Dispositivo - Error Comunicacion Dispensarios');
      end;
        if (swespera)and((now-horaespera)>3*tmsegundo) then
          swespera:=false;
        if not SwEspera then begin
          if not SwPasoBien then begin
            swespera:=false;
            inc(ContadorAlarma);
            goto L01;
          end;
          SwPasoBien:=false;
          SwEspera:=true;
          HoraEspera:=Now;
          AgregaLog('PosCiclo: '+IntToStr(PosCiclo)+' - '+'NumPaso: '+IntToStr(NumPaso));
          if PosicionRecibida(PosCiclo) then with TPosCarga[PosCiclo] do begin
            StrCiclo:=StrCiclo+inttostr(PosCiclo);
            while length(StrCiclo)>20 do
              delete(StrCiclo,1,1);
            try
              case NumPaso of
                // Los precios se leen solo si la posicion ya respondio al estatus
                0:if SwLeePrecios and (ComunicoAlgunaVez or (Estatus>0)) and PuedeSondear(PosCiclo) then begin
                    if LeePrecios(PosCiclo) then
                      SwLeePrecios:=false;
                  end;
                1:if (stciclo=xciclo)or(Estatus>1) then begin                           // ESTATUS
                    try
                      if (not swdeshabil) and PuedeSondear(PosCiclo) then begin   // no polea los que estan deshabilitados
                        EstatusAnt:=Estatus;
                        Estatus:=DameEstatus(PosCiclo);    // Aqui bota cuando no hay posicion activa
                        // Una falla aislada conserva el ultimo estatus conocido
                        if Estatus=0 then begin
                          inc(FallasEstatus);
                          if (EstatusAnt<>0) and (FallasEstatus<MaxFallasEstatus) then begin
                            AgregaLog('Sin respuesta de estatus Pos '+inttostr(PosCiclo)+' ('+inttostr(FallasEstatus)+'), se conserva estatus '+inttostr(EstatusAnt));
                            Estatus:=EstatusAnt;
                          end;
                        end
                        else begin
                          FallasEstatus:=0;
                          SinComunicacion:=False;
                          ComunicoAlgunaVez:=True;
                        end;
                        ContadorAlarma:=0;
                        if estatus=2 then begin
                          swdesp:=true;
                          SwTotalesLeidos:=false;
                          // Una nueva venta vuelve a habilitar la deteccion de su
                          // propio fin de venta, aunque la anterior ya se pago.
                          // (portado desde version X)
                          SwVentaPagada:=false;
                        end;
                        if (swdesp)and(estatus in [1,3,5]) then begin
                          AgregaLog('Detecto Fin Venta: '+inttostr(PosCiclo));
                          SwVigilaPreset:=false;
                          swdesp:=false;
                          SwStatusFV:=true;
                          SwLecturaFinalPendiente:=true;
                          SwLeeVenta:=true;
                          Estatus:=3;
                        end;
                        if (Estatusant=0)and(estatus=1) then begin
                          Swleeventa:=true;
                          for j:=1 to TPosCarga[PosCiclo].NoComb do
                            SwLeeTotales[j]:=true;
                          SwTotalesLeidos:=false;
                          SinComunicacion := False;
                        end;
                        if (EstatusAnt in [3,4])and(Estatus=1) then begin
                          if SwLecturaFinalPendiente then
                            Estatus:=3
                          else begin
                            swcargando:=false;
                            if (EsperaFinVenta=1) and (volumen>0) then
                              Estatus:=3
                            else
                              EsperaFinVenta:=0;
                          end;
                        end;
                        // Transaccion cobrada que la bomba mantiene abierta: se fuerza su
                        // cierre con Sale End y se desactiva al volver la bomba a reposo
                        if SwTransAbierta then begin
                          if (HoraSaleEnd=0) or (SecondsBetween(Now,HoraSaleEnd)>=10) then begin
                            if not SwSaleEndActivo then
                              AgregaLog('Transaccion abierta en bomba Pos '+inttostr(PosCiclo)+', se envia Sale End');
                            if EnviaSaleEnd(PosCiclo,true) then
                              SwSaleEndActivo:=true;
                            HoraSaleEnd:=Now;
                          end;
                        end
                        else if (FallasEstatus=0) and (Estatus in [1,5]) and (SwSaleEndActivo or (HoraSaleEnd<>0)) then begin
                          if EnviaSaleEnd(PosCiclo,false) then begin
                            AgregaLog('Bomba cerro la transaccion Pos '+inttostr(PosCiclo)+', se desactiva Sale End');
                            SwSaleEndActivo:=false;
                            HoraSaleEnd:=0;
                          end;
                        end;
                        // Una venta en curso se sigue sondeando en cada ciclo
                        if (estatusant = 0) and (estatus = 0) and
                           (not swdesp) and (not swcargando) and (not SwLecturaFinalPendiente) then
                        begin
                          SinComunicacion := True;
                          HoraDesconexion := Now;
                        end;
                        EstatusDispensarios;
                        if (((Estatusant=2) or (Estatusant=3)) and (Estatus=9)) then begin // Desautoriza
                          AgregaLog('Desautorizo posicion: '+inttostr(PosCiclo));
                          Esperamiliseg(300);
                          DetenerDespacho(PosCiclo);
                          Esperamiliseg(300);
                          ReanudaDespacho(PosCiclo);
                        end;
                        if SwLecturaFinalPendiente then
                          ActualizaCampoJSON(PosCiclo,'Estatus',2)
                        else
                          ActualizaCampoJSON(PosCiclo,'Estatus',estatus);
                      end;
                    except
                      AgregaLog('Error Estatus Pos: '+inttostr(PosCiclo));
                      AvanzaPosCiclo;
                      NumPaso:=1;
                      exit;
                    end;
                  end;
                2:if (swleeventa)and(estatus>0) then begin       // LEE VENTA TERMINADA
                    if not swdeshabil then begin   // no polea los que estan deshabilitados
                      AgregaLog('E> FIN DE VENTA: '+inttoclavenum(PosCiclo,2));
                      if DameLecturas(PosCiclo,Volumen,Precio,Importe,true) then begin
                        swleeventa:=false;
                        SwStatusFV:=false;
                        HoraOcc:=Now;
                        xvolumen:=ajustafloat(dividefloat(importe,precio),3);
                        if abs(volumen-xvolumen)>0.5 then
                          volumen:=xvolumen;
                        AgregaLog('R> '+FormatFloat('###,##0.00',Volumen)+' / '+FormatFloat('###,##0.00',precio)+' / '+FormatFloat('###,##0.00',importe));
                        if SwLecturaFinalPendiente then begin
                          SwLecturaFinalPendiente:=false;
                          swcargando:=false;
                          swdesp:=false;
                          SwStatusFV:=false;
                          if PosActual in [1..MCxP] then
                            SwLeeTotales[PosActual]:=true;
                        end;
                      end;
                      ActualizaCampoJSON(PosCiclo,'HoraOcc',FormatDateTime('yyyy-mm-dd',HoraOcc)+'T'+FormatDateTime('hh:nn',HoraOcc));
                      ActualizaCampoJSON(PosCiclo,'Volumen',Volumen);
                      ActualizaCampoJSON(PosCiclo,'Precio',precio);
                      ActualizaCampoJSON(PosCiclo,'Importe',importe);
                      if not SwLecturaFinalPendiente then
                        ActualizaCampoJSON(PosCiclo,'Estatus',estatus);
                    end;
                  end;
                3:if (estatus>0)and(not swdeshabil) then begin        // LEE TOTALES
                    if LeeTotalPosCiclo(PosCiclo,MangCiclo) then begin
                      AgregaLog('E> Lee Totales: '+inttoclavenum(PosCiclo,2)+' MangCiclo:'+IntToStr(MangCiclo)+' NoComb:'+IntToStr(TPosCarga[PosCiclo].NoComb));
                      if DameTotal(PosCiclo,MangCiclo,xTotalLitros)then
                      begin
                        TotalLitros[MangCiclo]:=xTotalLitros;
                        ApplyTotalLitrosToJSON(PosCiclo,TotalLitros);
                        AgregaLog('R> '+FormatFloat('###,###,##0.00',xTotalLitros));
                        SwLeeTotales[MangCiclo]:=false;
                        ReintentosTotal[MangCiclo]:=0;
                        SwTotalesLeidos:=true;
                        for j:=1 to NoComb do if SwLeeTotales[j] then
                          SwTotalesLeidos:=false;
                      end
                      else begin
                        // Reintenta la lectura del totalizador antes de darla
                        // por perdida indefinidamente. (portado desde version X)
                        Inc(ReintentosTotal[MangCiclo]);
                        if ReintentosTotal[MangCiclo]>=MaxReintentosTotal then begin
                          SwLeeTotales[MangCiclo]:=false;
                          ReintentosTotal[MangCiclo]:=0;
                          msgTotalError:='Sin respuesta de totalizador Pos '+
                                         IntToStr(PosCiclo)+' Manguera '+IntToStr(MangCiclo);
                          AgregaLog(msgTotalError);
                          // Libera tambien las solicitudes TOTAL que estaban
                          // esperando esta lectura, para que el cliente reciba
                          // un error y no acumule consultas pendientes.
                          for j:=1 to 200 do
                            if TabCmnd[j].SwActivo and (not TabCmnd[j].SwResp) and
                               (TabCmnd[j].Comando='TOTAL '+IntToStr(PosCiclo)) then begin
                              TabCmnd[j].SwNuevo:=false;
                              TabCmnd[j].SwResp:=true;
                              TabCmnd[j].Respuesta:=msgTotalError;
                              AgregaLog(LlenaStr(TabCmnd[j].Comando,'I',40,' ')+
                                        ' Respuesta: '+TabCmnd[j].Respuesta);
                            end;
                        end;
                      end;
                    end;
                  end;
                4:if (estatus=5)and(not swdeshabil)  then begin
                      SwVigilaPreset:=false;
                      AgregaLog('E> Autoriza Prepago: '+inttoclavenum(PosCiclo,2));
                      // Se autoriza la manguera levantada si despacha el producto del preset
                      if (SwPreset)and(PosPreset in [1..NoComb])and(PosMangLev in [1..NoComb])and
                         (TComb[PosPreset]=TComb[PosMangLev]) then begin
                        if EnviaPresetPesosBomba(PosCiclo,TipoPreset,ValorPreset) then
                          if AutorizaPm(PosCiclo,PosMangLev) then begin
                            swpreset2:=true;
                            IniciaVigilanciaPreset(PosCiclo);
                          end;
                      end
                      else if (swpreset)and(PosPreset=0) then begin
                        if EnviaPresetPesosBomba(PosCiclo,TipoPreset,ValorPreset) then
                          if Autoriza(PosCiclo) then begin
                            swpreset2:=true;
                            IniciaVigilanciaPreset(PosCiclo);
                          end;
                      end
                      else if SwPreset and (not PresetBloqLog) then begin
                        PresetBloqLog:=True;
                        AgregaLog('Preset no enviado Pos: '+IntToStr(PosCiclo)+' - PosPreset='+IntToStr(PosPreset)+
                                  ' PosMangLev='+IntToStr(PosMangLev));
                      end;
//                    end
                  end;
                5:if estatus in [2,8] then begin                 // LEE VENTA PROCESO
                    if not swdeshabil then begin   // no polea los que estan deshabilitados
                      AgregaLog('E> Lee Venta Proc: '+inttoclavenum(PosCiclo,2));
                      if DameLecturas(PosCiclo,Volumen,Precio,Importe,false) then
                        VigilaPresetExcedido(PosCiclo);
                      ActualizaCampoJSON(PosCiclo,'Volumen',volumen);
                      ActualizaCampoJSON(PosCiclo,'Importe',importe);
                      ActualizaCampoJSON(PosCiclo,'Precio',precio);
                    end;
                  end;
                6:ProcesaComandos;
                7:begin          // CAMBIA PRECIO
                    if not swdeshabil then begin   // no polea los que estan deshabilitados
                      if (TCambioPrecN1) and (estatus=1) then begin
                        AgregaLog('E> Cambia Precio: '+inttoclavenum(PosCiclo,2));
                        if CambiaPrecios(PosCiclo) then
                          TCambioPrecN1:=false;
                      end;
                    end;
                  end;
              end;
            finally
              swespera:=false;
            end;
      L01:
            SwPasoBien:=true;
            with TPosCarga[PosCiclo] do begin
              case estatus of
                2:swcargando:=true;
                3:if NumPaso=1 then begin
                    SwLeeVenta:=true;
                    ContLeeVenta:=0;
                  end;
              end;

              inc(NumPaso);
              if (NumPaso=2)and(not SwLeeVenta) then
                NumPaso:=3;
              if (NumPaso=3) then begin
                if (swleeventa)and(contleeventa<3) then begin
                  NumPaso:=2;
                  inc(contleeventa);
                end
                else if (not LeeTotalPosCiclo(PosCiclo,MangCiclo)) then
                  NumPaso:=4;
              end;
              if (NumPaso=4) and (not estatus in [5,9]) then
                NumPaso:=5;
              if (NumPaso=5) and (estatus<>2) and (estatus<>8) then  // no esta ni estaba despachando
                NumPaso:=6;
              if (NumPaso=6) and (PosCiclo<MaxPosCarga) then
                NumPaso:=7;
              if (NumPaso=7) then begin
                swprec:=TPosCarga[PosCiclo].TCambioPrecN1;
                if not swprec then
                  NumPaso:=8;
              end;


              if NumPaso>=8 then begin
                AvanzaPosCiclo;
                if TPosCarga[PosCiclo].SwLeePrecios then
                  NumPaso:=0
                else
                  NumPaso:=1;
              end;
            end;
          end
          else begin
            // Los huecos de INITIALIZE se reportan en estatus, pero no se sondean.
            NumPaso:=0;
            AvanzaPosCiclo;
            SwEspera:=false;
          end;
        end;
      end; { fin modo normal (else SwModoEmulacion) }
    except
      on e:Exception do begin
        AgregaLog('Error Timer1: '+e.Message);
        GuardarLog(0);
        inc(NumPaso);
        AvanzaPosCiclo;
      end;
    end;
  finally
    try
      if (conectado) and (xTurnoSocket=3) then
        Responder(TlkJSON.GenerateText(rootJSON));
    except
      on e:Exception do
        AgregaLog('Excepcion Timer1Timer Socket: '+e.Message);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.AvanzaPosCiclo;
begin
  try
    repeat
      inc(PosCiclo);
      if PosCiclo>MaxPosCarga then begin
        EstatusDispensarios;
        PosCiclo:=1;
        inc(StCiclo);
        if StCiclo>2 then
          StCiclo:=0;
      end;
      PonPuertoPos(PosCiclo);
    until TPosCarga[PosCiclo].SwRecibida and
          ((stciclo=TPosCarga[PosCiclo].xCiclo)or(TPosCarga[PosCiclo].Estatus>1));
  except
    on e:Exception do begin
      AgregaLog('Error AvanzaPosCiclo: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.pSerial2TriggerAvail(CP: TObject;
  Count: Word);
var i : integer;  
begin
   for i:=1 to Count do begin
     sRespuesta2:= sRespuesta2 + pSerial2.GetChar;
   end;
   i:= length(sRespuesta2);
   if ( ( i>=iBytesEsperados ) ) then
      bListo2:= true
   else
      newtimer(etTimeOut2,MSecs2Ticks(GtwTimeout));
end;

procedure Togcvdispensarios_wayne2w.pSerial2TriggerData(CP: TObject;
  TriggerHandle: Word);
begin
  try
    if ( TriggerHandle=wTriggerEOT ) then
       bEndOfText:= true
    else
       bLineFeed:= true;
  except
    on e:Exception do begin
      AgregaLog('Error pSerialTriggerData: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;

function Togcvdispensarios_wayne2w.TransmiteComando2(
  DataBlock: string): boolean;
var ss:string;
    iMaxIntentos,i,
    iNoIntento    :integer;
    bOk           :boolean;
begin
  result:=false;
  try
    Timer1.Enabled:=False;
    try
      iMaxIntentos:=GtwIntentos;
      iBytesEsperados:=13;
      iNoIntento:= 0;
      bOk:=false;
      repeat
         inc(iNoIntento);
         bListo2:= false;
         bEndOfText:= false;
         bLineFeed:= false;
         sRespuesta2:= '';
         pSerial2.FlushInBuffer;
         pSerial2.FlushOutBuffer;
         ss:=StrToHexSep(DataBlock);
         AgregaLog('E  '+ss);
         for i:= 1 to length ( DataBlock ) do begin
            pSerial2.PutChar(DataBlock[i]);
            repeat
               pSerial2.ProcessCommunications;
            until ( pSerial2.OutBuffUsed=0 );
         end;
         if ( not bOk ) then begin
            newtimer(etTimeOut2,MSecs2Ticks(GtwTimeout));
            repeat
               ServiceThread.ProcessRequests(False);
            until ( ( bListo2 ) or ( timerexpired(etTimeOut2) ) or ( not pSerial2.Open ) );
            // StrToHexSep no admite cadenas vacias
            if sRespuesta2<>'' then
              AgregaLog('R  ('+IntToStr(length(sRespuesta2))+') '+StrToHexSep(sRespuesta2))
            else
              AgregaLog('R  (0) Sin respuesta');
            if ( bListo2 ) then begin
              if length(sRespuesta2)=13 then
                bOk:=true;
            end;
            if ( not bOk ) then begin
               if  ( iNoIntento<iMaxIntentos ) then sleep(GtwTiempoCmnd);
            end;
         end;
      until ( ( bOk ) or ( iNoIntento>=iMaxIntentos ) or ( not pSerial2.Open ) );
      result:= bOk;
    except
      on e:Exception do begin
        AgregaLog('Error TransmiteComando1: '+e.Message);
        GuardarLog(0);
      end;
    end;
  finally
    // HALT o INITIALIZE pueden llegar mientras se espera respuesta
    Timer1.Enabled:=estado>0;
  end;
end;

procedure Togcvdispensarios_wayne2w.PonPuertoPos(xpos: integer);
begin
  if MaxPosCarga>=WtwPosIniExt then begin
    if (xpos>=WtwPosIniExt) then begin // Parte Extendida
      SegmActual:=2;
    end
    else begin
      SegmActual:=1;
    end;
  end;
end;

function Togcvdispensarios_wayne2w.IniciaPSerial2(
  datosPuerto: string): string;
var
  puerto:string;
begin
  try
    if pSerial2.Open then begin
      Result:='False|El puerto ya se encontraba abierto|';
      Exit;
    end;

    puerto:=ExtraeElemStrSep(datosPuerto,2,',');
    if Length(puerto)>=4 then begin
      if StrToIntDef(Copy(puerto,4,Length(puerto)-3),-99)=-99 then begin
        Result:='False|Favor de indicar un numero de puerto correcto|';
        Exit;
      end
      else
        pSerial2.ComNumber:=StrToInt(Copy(puerto,4,Length(puerto)-3));
    end
    else begin
      if StrToIntDef(ExtraeElemStrSep(datosPuerto,2,','),-99)=-99 then begin
        Result:='False|Favor de indicar un numero de puerto correcto|';
        Exit;
      end
      else
        pSerial2.ComNumber:=StrToInt(ExtraeElemStrSep(datosPuerto,2,','));
    end;

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,3,','),-99)=-99 then begin
      Result:='False|Favor de indicar los baudios correctos|';
      Exit;
    end
    else
      pSerial2.Baud:=StrToInt(ExtraeElemStrSep(datosPuerto,3,','));

    if ExtraeElemStrSep(datosPuerto,4,',')<>'' then begin
      case ExtraeElemStrSep(datosPuerto,4,',')[1] of
        'N':pSerial2.Parity:=pNone;
        'E':pSerial2.Parity:=pEven;
        'O':pSerial2.Parity:=pOdd;
        else begin
          Result:='False|Favor de indicar una paridad correcta [N,E,O]|';
          Exit;
        end;
      end;
    end
    else begin
      Result:='False|Favor de indicar una paridad [N,E,O]|';
      Exit;
    end;

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,5,','),-99)=-99 then begin
      Result:='False|Favor de indicar los bits de datos correctos|';
      Exit;
    end
    else
      pSerial2.DataBits:=StrToInt(ExtraeElemStrSep(datosPuerto,5,','));

    if StrToIntDef(ExtraeElemStrSep(datosPuerto,6,','),-99)=-99 then begin
      Result:='False|Favor de indicar los bits de paro correctos|';
      Exit;
    end
    else
      pSerial2.StopBits:=StrToInt(ExtraeElemStrSep(datosPuerto,6,','));
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

procedure Togcvdispensarios_wayne2w.ServiceStop(Sender: TService;
  var Stopped: Boolean);
begin
  GuardarLog(0);
end;

procedure Togcvdispensarios_wayne2w.ServiceShutdown(Sender: TService);
begin
  GuardarLog(0);
end;

procedure Togcvdispensarios_wayne2w.ServiceDestroy(Sender: TObject);
begin
  GuardarLog(0);
end;

procedure Togcvdispensarios_wayne2w.ActivaModoPrepago(folio: Integer;
  msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if xpos=0 then begin
      for xpos:=1 to MaxPosCarga do begin
        TPosCarga[xpos].ModoOpera:='Prepago';
        if SwModoEmulacion then
          EmuPos[xpos].HoraProxVenta:=0;
      end;
    end
    else if (xpos in [1..maxposcarga]) then begin
      TPosCarga[xpos].ModoOpera:='Prepago';
      if SwModoEmulacion then
        EmuPos[xpos].HoraProxVenta:=0;
    end;

    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.ActualizaCampoJSON(xpos: Integer;
  campo: string; valor: Variant);
var
  posArr : TlkJSONlist;
  posObj : TlkJSONObject;
  field  : TlkJSONbase;
  i      : Integer;
begin
  try
    if rootJSON = nil then
      AgregaLog('rootJSON is nulo');

    posArr := TlkJSONlist(rootJSON.Field['PosCarga']);
    if posArr = nil then
      AgregaLog('No se encontro "PosCarga" en rootJSON.');

    for i := 0 to posArr.Count - 1 do
    begin
      posObj := TlkJSONObject(posArr.Child[i]);
      if posObj = nil then
        Continue;

      if (posObj.Field['DispenserId'] <> nil) and
         (posObj.Field['DispenserId'].Value = xpos) then
      begin
      end
      else if (posObj.Field['DispenserId'] = nil) and (i + 1 = xpos) then
      begin
      end
      else
        Continue;

      field := posObj.Field[campo];

      if field <> nil then
        field.Value := valor;

      Exit;
    end;

    AgregaLog('DispenserId no encontrado en PosCarga.');
  except
    on e:Exception do begin
      AgregaLog('Error ActualizaCampoJSON: '+e.Message+'|');
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.AddPeticionJSON(const aFolio: Integer;
  const aResultado: string);
var
  petArr : TlkJSONlist;
  petObj : TlkJSONObject;
begin
  try
    if rootJSON = nil then
      AgregaLog('rootObj es nulo');

    petArr := TlkJSONlist(rootJSON.Field['Peticiones']);

    if petArr = nil then
    begin
      petArr := TlkJSONlist.Create;
      TlkJSONobject(rootJSON).Add('Peticiones', petArr);
    end;

    while petArr.Count >= 2 do
      petArr.Delete(0);

    petObj := TlkJSONObject.Create;
    petObj.Add('Folio',     aFolio);
    petObj.Add('Resultado', aResultado);

    petArr.Add(petObj);
    respJson:=True;
  except
    on e:Exception do begin
      AgregaLog('Error AddPeticionJSON: '+e.Message+'|');
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.ApplyTotalLitrosToJSON(
  const xpos: Integer; const TotalLitros: array of Real);
var
  posCargaList : TlkJSONlist;
  hosesList    : TlkJSONlist;
  posObj       : TlkJSONobject;
  hoseObj      : TlkJSONobject;
  totalNode    : TlkJSONbase;
  hoseIdx      : Integer;
  posIndex0    : Integer;
begin
  posCargaList := rootJSON.Field['PosCarga'] as TlkJSONlist;
  if posCargaList = nil then
    Exit;

  posIndex0 := -1;
  for hoseIdx := 0 to posCargaList.Count - 1 do
    if TlkJSONObject(posCargaList.Child[hoseIdx]).Field['DispenserId'].Value = xpos then
    begin
      posIndex0 := hoseIdx;
      Break;
    end;
  if posIndex0 < 0 then
    Exit;

  posObj   := TlkJSONobject(posCargaList.Child[posIndex0]);
  hosesList := posObj.Field['Hoses'] as TlkJSONlist;
  if hosesList = nil then
    Exit;

  for hoseIdx := 0 to hosesList.Count - 1 do
  begin
    if hoseIdx > High(TotalLitros) then
      Break;

    hoseObj := TlkJSONobject(hosesList.Child[hoseIdx]);

    totalNode := hoseObj.Field['Total'];
    if totalNode <> nil then
      totalNode.Value := TotalLitros[hoseIdx];
  end;
end;

procedure Togcvdispensarios_wayne2w.AutorizarVenta(folio: Integer;
  msj: string);
var
  cmd,cantidad,posCarga,comb,finv:string;
begin
  try

    if StrToFloatDef(ExtraeElemStrSep(msj,4,'|'),0)>0 then begin
      cmd:='OCL';
      cantidad:=ExtraeElemStrSep(msj,4,'|');
    end
    else if StrToFloatDef(ExtraeElemStrSep(msj,3,'|'),-99)<>-99 then begin
      cmd:='OCC';
      cantidad:=ExtraeElemStrSep(msj,3,'|');
    end
    else begin
      AddPeticionJSON(folio,'False|Favor de indicar la cantidad que se va a despachar|');
      Exit;
    end;

    posCarga:=ExtraeElemStrSep(msj,1,'|');

    if posCarga='' then begin
      AddPeticionJSON(folio,'False|Favor de indicar la posicion de carga|');
      Exit;
    end;

    comb:=ExtraeElemStrSep(msj,2,'|');

    if comb='' then
      comb:='00';

    finv:=ExtraeElemStrSep(msj,5,'|');

    if finv='0' then
      finv:='1'
    else
      finv:='0';

    AddPeticionJSON(folio,'True|'+IntToStr(EjecutaComando(cmd+' '+posCarga+' '+cantidad+' '+comb+' '+finv))+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.Bloquear(folio: Integer; msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);

    if xpos<0 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if (xpos<=MaxPosCarga) then begin
      if xpos=0 then begin
        for xpos:=1 to MaxPosCarga do
          TPosCarga[xpos].SwDesHabil:=True;
        AddPeticionJSON(folio, 'True|');
      end
      else if (xpos in [1..maxposcarga]) then begin
        TPosCarga[xpos].SwDesHabil:=True;
        AddPeticionJSON(folio, 'True|');
      end;
    end
    else AddPeticionJSON(folio, 'False|Posicion no Existe|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.DesactivaModoPrepago(folio: Integer;
  msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if xpos=0 then begin
      for xpos:=1 to MaxPosCarga do begin
        TPosCarga[xpos].ModoOpera:='Normal';
        if SwModoEmulacion then
          EmuProgramaProxVenta(xpos, True);
      end;
    end
    else if (xpos in [1..maxposcarga]) then begin
      TPosCarga[xpos].ModoOpera:='Normal';
      if SwModoEmulacion then
        EmuProgramaProxVenta(xpos, True);
    end;

    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.Desbloquear(folio: Integer;
  msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);

    if xpos<0 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if (xpos<=MaxPosCarga) then begin
      if xpos=0 then begin
        for xpos:=1 to MaxPosCarga do
          TPosCarga[xpos].SwDesHabil:=False;
        AddPeticionJSON(folio, 'True|');
      end
      else if (xpos in [1..maxposcarga]) then begin
        TPosCarga[xpos].SwDesHabil:=False;
        AddPeticionJSON(folio, 'True|');
      end;
    end
    else AddPeticionJSON(folio, 'False|Posicion no Existe|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.Detener(folio: Integer);
begin
  try
    if estado=-1 then begin
      AddPeticionJSON(folio, 'False|El proceso no se ha iniciado aun|');
      Exit;
    end;

    if not detenido then begin
      if not SwModoEmulacion then begin
        pSerial.Open:=False;
        pSerial.Tracing:= tlOff;
        pSerial.Open:= false;
        pSerial.DTR:= false;
        pSerial.RTS:= false;
      end
      else
        AgregaLog('EMU: HALT recibido');
      Timer1.Enabled:=False;
      Timer2.Enabled:=True;
      detenido:=True;
      estado:=0;
      SetEstadoJSON(estado);
      AddPeticionJSON(folio, 'True|');
    end
    else
      AddPeticionJSON(folio, 'False|El proceso ya habia sido detenido|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|'+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.DetenerVenta(folio: Integer;
  msj: string);
begin
  try
    if StrToIntDef(msj,-1)=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    AddPeticionJSON(folio, 'True|'+IntToStr(EjecutaComando('DVC '+msj))+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.FinVenta(folio: Integer; msj: string);
begin
  try
    if StrToIntDef(msj,-1)=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    AddPeticionJSON(folio, 'True|'+IntToStr(EjecutaComando('FINV '+msj))+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.GuardarLog(folio: Integer);
begin
  try
    horaLog:=Now;
    AgregaLog(InfoVersionModulo('UIGASWAYNE2W'));
    AgregaLog('Fecha y hora de arranque: '+FechaHoraExtToStr(HoraArranque));
    ListaLog.SaveToFile(rutaLog+'\LogDisp'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
    GuardarLogPetRes(0);
    if folio>0 then
      AddPeticionJSON(folio, 'True|'+rutaLog+'\LogDisp'+FiltraStrNum(FechaHoraToStr(Now))+'.txt|');
  except
    on e:Exception do if folio>0 then
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.GuardarLogPetRes(folio: Integer);
begin
  try
    AgregaLogPetRes(InfoVersionModulo('UIGASWAYNE2W'));
    AgregaLogPetRes('Fecha y hora de arranque: '+FechaHoraExtToStr(HoraArranque));
    ListaLogPetRes.SaveToFile(rutaLog+'\LogDispPetRes'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
    if folio>0 then
      AddPeticionJSON(folio,'True|');
  except
    on e:Exception do begin
      AgregaLog('False|Excepcion: '+e.Message+'|');
      GuardarLog(0);
      if folio>0 then
        AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.IniciaPrecios(folio: Integer;
  msj: string);
var
  ss:string;
  precioComb:Double;
  xpos,i:Integer;
begin
  try
    if EjecutaComando('CPREC '+msj)>0 then
      AddPeticionJSON(folio, 'True|')
    else
      AddPeticionJSON(folio, 'False|No fue posible aplicar comando de cambio de precios|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.Iniciar(folio: Integer);
var i,j:Integer;
    haspObj   : OleVariant;
    haspPath  : string;
    haspResult: string;
    haspMessage:string;
begin
  try
    { --------------------------------------------------------- }
    { Validacion HASP: se comprueba la llave antes de arrancar  }
    { --------------------------------------------------------- }
//    if not SwModoEmulacion then begin
//      try
//        haspPath    := ExtractFilePath(ParamStr(0));
//        haspObj     := CreateOleObject('HaspDelphiAdapter.HaspAdapter');
//        haspResult  := haspObj.CheckKey(haspPath, GSentinelKey);
//        haspMessage := ExtraeElemStrSep(haspResult,2,'|');
//        haspResult  := ExtraeElemStrSep(haspResult,1,'|');
//
//        AgregaLog('HASP CheckKey resultado: '+haspResult);
//        if haspResult <> 'True' then begin
//          AgregaLog('HASP: llave invalida, servicio no iniciado - ' + haspMessage);
//          AddPeticionJSON(folio, 'False|Llave de seguridad HASP no valida:' + haspMessage + '|');
//          GuardarLog(0);
//          Exit;
//        end;
//      except
//        on e:Exception do begin
//          AgregaLog('HASP: error al verificar llave: '+e.Message);
//          GuardarLog(0);
//          AddPeticionJSON(folio, 'False|Error al verificar llave HASP: '+e.Message+'|');
//          Exit;
//        end;
//      end;
//    end
//    else
//      AgregaLog('HASP: Se omitió validación de SentinelKey por modo emulado');

    if not SwModoEmulacion then begin
      { Modo normal: abrir puerto serial }
      if (not pSerial.Open) then begin
        if (estado=-1) then begin
          AddPeticionJSON(folio, 'False|No se han recibido los parametros de inicializacion|');
          Exit;
        end
        else if detenido then
          pSerial.Open:=True;
      end;

      wTriggerEOT:= pSerial.AddDataTrigger(#$F0,true);
      wTriggerLF:= pSerial.AddDataTrigger(#$8A,true);
    end
    else begin
      { Modo emulacion: inicializar posiciones como conectadas }
      AgregaLog('EMU: Iniciando emulacion para '+IntToStr(MaxPosCarga)+' posiciones');
      for i:=1 to MaxPosCarga do begin
        if not TPosCarga[i].SwRecibida then
          Continue;
        with TPosCarga[i] do begin
          Estatus:=1;
          EstatusAnt:=1;
          SwDeshabil:=False;
          SwCargando:=False;
          SwPreset:=False;
          SwPreset2:=False;
          SwLeeVenta:=False;
          SwStatusFV:=False;
          SwLecturaFinalPendiente:=False;
          SwCambiaPrecio:=False;
          SwLeePrecios:=False;
          Importe:=0;
          Volumen:=0;
          Precio:=0;
          EsperaFinVenta:=0;
          SinComunicacion:=False;
        end;
        with EmuPos[i] do begin
          PresetMonto:=0;
          PresetTipo:=0;
          PrecioVenta:=0;
          CombVenta:=0;
          FlujoLps:=0.35 + Random * 0.15;
          HoraUltTick:=Now;
          HoraTransic:=Now;
          HoraProxVenta:=0;
          VentaFicticia:=False;
        end;
        if UpperCase(Trim(TPosCarga[i].ModoOpera)) <> 'PREPAGO' then
          EmuProgramaProxVenta(i, True);
        ActualizaCampoJSON(i,'Estatus',1);
      end;
    end;

    detenido:=False;
    estado:=1;
    numPaso:=0;
    SwPasoBien:=true;
    PosCiclo:=1;
    swespera:=False;
    StCiclo:=0;
    Timer1.Enabled:=True;
    Timer2.Enabled:=False;
    SetEstadoJSON(estado);
    AddPeticionJSON(folio, 'True|');
    Responder(TlkJSON.GenerateText(rootJSON));
  except
    on e:Exception do begin
      AgregaLog('Excepcion Iniciar: '+e.Message+'|');
      GuardarLog(0);
      if folio>0 then
        AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
    end;
  end;
end;

procedure Togcvdispensarios_wayne2w.Login(folio: Integer; mensaje: string);
var
  usuario,password:string;
begin
  usuario:=ExtraeElemStrSep(mensaje,1,'|');
  password:=ExtraeElemStrSep(mensaje,2,'|');
  if MD5(usuario+'|'+FormatDateTime('yyyy-mm-dd',Date)+'T'+FormatDateTime('hh:nn',Now))<>password then
    AddPeticionJSON(folio, 'False|Password invalido|')
  else begin
    Token:=MD5(usuario+'|'+FormatDateTime('yyyy-mm-dd',Date)+'T'+FormatDateTime('hh:nn',Now));
    AddPeticionJSON(folio, 'True|'+Token+'|')
  end;
end;

procedure Togcvdispensarios_wayne2w.Logout(folio: Integer);
begin
  Token:='';
  AddPeticionJSON(folio, 'True|')
end;

procedure Togcvdispensarios_wayne2w.ObtenerLog(folio, r: Integer);
var
  i:Integer;
  log:string;
begin
  if r=0 then begin
    AddPeticionJSON(folio, 'False|No se indico el numero de registros|');
    Exit;
  end;

  if ListaLog.Count<1 then begin
    AddPeticionJSON(folio, 'False|No hay registros en el log|');
    Exit;
  end;

  i:=ListaLog.Count-(r+1);
  if i<1 then i:=0;

  log:='True|';

  for i:=i to ListaLog.Count-1 do
    log:=log+ListaLog[i]+'|';

  AddPeticionJSON(folio, log);
end;

procedure Togcvdispensarios_wayne2w.ObtenerLogPetRes(folio, r: Integer);
var
  i:Integer;
  log:string;
begin
  if r=0 then begin
    AddPeticionJSON(folio, 'False|No se indico el numero de registros|');
    Exit;
  end;

  if ListaLogPetRes.Count<1 then begin
    AddPeticionJSON(folio, 'False|No hay registros en el log de peticiones|');
    Exit;
  end;

  i:=ListaLogPetRes.Count-(r+1);
  if i<1 then i:=0;

  log:='True|';

  for i:=i to ListaLogPetRes.Count-1 do
    log:=log+ListaLogPetRes[i]+'|';

  AddPeticionJSON(folio, log);
end;

procedure Togcvdispensarios_wayne2w.ReanudarVenta(folio: Integer;
  msj: string);
begin
  try
    if StrToIntDef(msj,-1)=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    AddPeticionJSON(folio, 'True|'+IntToStr(EjecutaComando('REANUDAR '+msj))+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.RespuestaComando(folio: Integer;
  msj: string);
var
  resp:string;
begin
  try
    if StrToIntDef(msj,-1)=-1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente el numero de folio de comando|');
      Exit;
    end;

    resp:=ResultadoComando(StrToInt(msj));

    if (UpperCase(Copy(resp,1,2))='OK') then begin
      if Length(resp)>2 then
        resp:=copy(resp,3,Length(resp)-2)
      else
        resp:='';
      AddPeticionJSON(folio, 'True|'+resp);
    end
    else
      AddPeticionJSON(folio, 'False|'+resp+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.SetEstadoJSON(const AEstado: Integer);
var
  estadoNode: TlkJSONbase;
begin
  estadoNode := rootJSON.Field['Estado'];

  if Assigned(estadoNode) then
    estadoNode.Value := AEstado
  else
    TlkJSONObject(rootJSON).Add('Estado', TlkJSONnumber.Generate(AEstado));
end;

procedure Togcvdispensarios_wayne2w.Shutdown(folio: Integer);
begin
  if estado>0 then
    AddPeticionJSON(folio, 'False|El servicio esta en proceso, no fue posible detenerlo|')
  else begin
    AddPeticionJSON(folio, 'True|');
    ServiceThread.Terminate;
  end;
end;

procedure Togcvdispensarios_wayne2w.Terminar(folio: Integer);
begin
  if estado>0 then
    AddPeticionJSON(folio, 'False|El servicio no esta detenido, no es posible terminar la comunicacion|')
  else begin
    Timer1.Enabled:=False;
    if not SwModoEmulacion then
      pSerial.Open:=False;
    LPrecios[1]:=0;
    LPrecios[2]:=0;
    LPrecios[3]:=0;
    LPrecios[4]:=0;
    estado:=-1;
    SetEstadoJSON(estado);
    AddPeticionJSON(folio, 'True|');
  end;
end;

procedure Togcvdispensarios_wayne2w.TotalesBomba(folio: Integer;
  msj: string);
var
  xpos,xfolioCmnd,i:Integer;
  valor:string;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos<1 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    xfolioCmnd:=EjecutaComando('TOTAL'+' '+IntToStr(xpos));

    // Sin despacho desde la ultima lectura, el comando se resuelve con los totales en memoria
    if (xfolioCmnd>0) and (xpos<=MaxPosCarga) and (TPosCarga[xpos].SwTotalesLeidos) then begin
      for i:=1 to 200 do if (TabCmnd[i].SwActivo) and (TabCmnd[i].folio=xfolioCmnd) then begin
        with TPosCarga[xpos] do
          TabCmnd[i].Respuesta:='OK'+FormatFloat('0.000',ToTalLitros[1])+'|'+FormatoMoneda(ToTalLitros[1]*LPrecios[TComb[1]])+'|'+
                                     FormatFloat('0.000',ToTalLitros[2])+'|'+FormatoMoneda(ToTalLitros[2]*LPrecios[TComb[2]])+'|'+
                                     FormatFloat('0.000',ToTalLitros[3])+'|'+FormatoMoneda(ToTalLitros[3]*LPrecios[TComb[3]]);
        TabCmnd[i].SwNuevo:=false;
        TabCmnd[i].SwResp:=true;
        AgregaLog(LlenaStr(TabCmnd[i].Comando,'I',40,' ')+' Respuesta: '+TabCmnd[i].Respuesta);
        Break;
      end;
    end;

    valor:=IfThen(xfolioCmnd>0, 'True', 'False');

    AddPeticionJSON(folio, valor+'|0|0|0|0|0|0|'+IntToStr(xfolioCmnd)+'|')
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_wayne2w.Timer2Timer(Sender: TObject);
var
  i:Integer;
  json:String;
begin
  try
    try
      Timer2.Enabled:=False;
      if not conectado then begin
        socketResponse:=nil;
        try
          ClientSocket1.Active := False;
        except
        end;
        Sleep(500);
        ClientSocket1.Active := True;
        for i:=0 to 100 do begin
          Sleep(10);
          if conectado then Break;
        end;
        if not conectado then Exit;
      end;

      if not respJson then
        Responder('PING')
      else
        Responder(TlkJSON.GenerateText(rootJSON));

      if estado>0 then begin
        Timer2.Enabled:=False;
        Timer1.Enabled:=True;
      end;
    except
      on e:Exception do begin
        AgregaLog('Error Timer2Timer: '+e.Message);
        GuardarLog(0);
      end;
    end;
  finally
    Timer2.Enabled := (not conectado) or (estado <= 0);
  end;
end;

procedure Togcvdispensarios_wayne2w.ClientSocket1Connect(Sender: TObject;
  Socket: TCustomWinSocket);
begin
  conectado:=True;
  horaAct:=Now;
end;

procedure Togcvdispensarios_wayne2w.ClientSocket1Disconnect(
  Sender: TObject; Socket: TCustomWinSocket);
begin
  conectado:=False;
  socketResponse:=nil;
  Timer1.Enabled:=False;
  Timer2.Enabled:=True;
end;

procedure Togcvdispensarios_wayne2w.ClientSocket1Read(Sender: TObject;
  Socket: TCustomWinSocket);
  var
    mensaje,comando,parametro:string;
    i,folio:Integer;
    metodoEnum:TMetodos;
begin
  try
    horaAct:=Now;
    mensaje:=Socket.ReceiveText;
    if mensaje<>'' then begin
      AgregaLogPetRes('R '+mensaje);

      folio:=StrToIntDef(ExtraeElemStrSep(mensaje,1,'|'),0);

      comando:=UpperCase(ExtraeElemStrSep(mensaje,3,'|'));

      if NoElemStrSep(mensaje,'|')>3 then begin
        for i:=4 to NoElemStrSep(mensaje,'|') do
          parametro:=parametro+ExtraeElemStrSep(mensaje,i,'|')+'|';

        if parametro[Length(parametro)]='|' then
          Delete(parametro,Length(parametro),1);
      end;

      metodoEnum := TMetodos(GetEnumValue(TypeInfo(TMetodos), comando+'_e'));

      case metodoEnum of

        NOTHING_e:
          AddPeticionJSON(folio, 'True|');

        INITIALIZE_e:
          Inicializar(folio,parametro);

        PARAMETERS_e:
          AddPeticionJSON(folio, 'True|');

        PRICES_e:
          IniciaPrecios(folio, parametro);

        AUTHORIZE_e:
          AutorizarVenta(folio, parametro);

        STOP_e:
          DetenerVenta(folio, parametro);

        START_e:
          ReanudarVenta(folio, parametro);

        SELFSERVICE_e:
          ActivaModoPrepago(folio, parametro);

        FULLSERVICE_e:
          DesactivaModoPrepago(folio, parametro);

        BLOCK_e:
          Bloquear(folio, parametro);

        UNBLOCK_e:
          Desbloquear(folio, parametro);

        PAYMENT_e:
          FinVenta(folio, parametro);

        TOTALS_e:
          TotalesBomba(folio, parametro);

        HALT_e:
          Detener(folio);

        RUN_e:
          Iniciar(folio);

        SHUTDOWN_e:
          Shutdown(folio);

        TERMINATE_e:
          Terminar(folio);

        LOGIN_e:
          Login(folio,parametro);

        LOGOUT_e:
          Logout(folio);

        TRACE_e:
          GuardarLog(folio);

        SAVELOGREQ_e:
          GuardarLogPetRes(folio);

        RESPCMND_e:
          RespuestaComando(folio, parametro);

        LOG_e:
          ObtenerLog(folio, StrToIntDef(parametro, 0));

        LOGREQ_e:
          ObtenerLogPetRes(folio, StrToIntDef(parametro, 0));

      else
        AddPeticionJSON(folio, 'False|Comando desconocido|');
      end;

      socketResponse:=Socket;
    end;
  except
    on e:Exception do begin
      AgregaLogPetRes('Error ClientSocket1Read: '+e.Message);
      GuardarLog(0);
    end;
  end;
end;


function Togcvdispensarios_wayne2w.EmuPrecioVenta(const xPosCarga,
  xComb: Integer): Real;
var
  i: Integer;
begin
  Result:=0;
  try
    if (xComb in [1..4]) and (LPrecios[xComb] > 0) then
      Result:=LPrecios[xComb];

    if (Result <= 0) and (xPosCarga in [1..MaxPosCarga]) then begin
      with TPosCarga[xPosCarga] do begin
        for i:=1 to NoComb do begin
          if (TComb[i] = xComb) and (TPrecio[i] > 0) then begin
            Result:=TPrecio[i];
            Break;
          end;
        end;
      end;
    end;

    { Fallback para que la emulacion avance aunque aun no hayan llegado precios }
    if Result <= 0 then begin
      case xComb of
        1: Result:=24.00;
        2: Result:=25.80;
        3: Result:=26.00;
      else
        Result:=24.50;
      end;
    end;
  except
    Result:=24.50;
  end;
end;

function Togcvdispensarios_wayne2w.EmuCombustibleAleatorio(
  const xPosCarga: Integer): Integer;
var
  n, idx: Integer;
begin
  Result:=1;
  try
    if not (xPosCarga in [1..MaxPosCarga]) then
      Exit;

    with TPosCarga[xPosCarga] do begin
      if NoComb <= 0 then
        Exit;

      if NoComb = 1 then begin
        Result:=TComb[1];
        Exit;
      end;

      { En Mexico normalmente Magna se vende mas; tomamos el primer combustible
        como el mas frecuente y dejamos variacion para los demas. }
      n:=Random(100);
      if n < 70 then
        idx:=1
      else if n < 90 then
        idx:=2
      else
        idx:=Random(NoComb) + 1;

      if idx < 1 then
        idx:=1;
      if idx > NoComb then
        idx:=NoComb;

      Result:=TComb[idx];
    end;
  except
    Result:=1;
  end;
end;

function Togcvdispensarios_wayne2w.EmuEsperaProxVentaSeg(
  const xPosCarga: Integer): Integer;
var
  h, minSeg, maxSeg: Integer;
begin
  try
    h:=HourOf(Now);

    { Ritmo por hora del dia: mas movimiento manana/tarde, menos de noche. }
    if (((h >= 6) and (h <= 9)) or
        ((h >= 13) and (h <= 15)) or
        ((h >= 17) and (h <= 20))) then begin
      minSeg:=35;
      maxSeg:=120;
    end
    else if ((h >= 22) or (h <= 5)) then begin
      minSeg:=160;
      maxSeg:=420;
    end
    else begin
      minSeg:=70;
      maxSeg:=240;
    end;

    { Ajuste simple por tamano de estacion: mas posiciones, mas rotacion. }
    if MaxPosCarga <= 4 then begin
      minSeg:=minSeg + 25;
      maxSeg:=maxSeg + 80;
    end
    else if MaxPosCarga >= 8 then begin
      minSeg:=Round(minSeg * 0.75);
      maxSeg:=Round(maxSeg * 0.85);
    end;

    if maxSeg < minSeg then
      maxSeg:=minSeg + 30;

    Result:=minSeg + Random(maxSeg - minSeg + 1) + Random(15);
  except
    Result:=120;
  end;
end;

function Togcvdispensarios_wayne2w.EmuImporteVentaFicticia: Real;
var
  n: Integer;
begin
  n:=Random(100);

  { Importes comunes de carga en Mexico, en multiplos cerrados. }
  if n < 8 then
    Result:=100 + (50 * Random(3))       { 100..200 }
  else if n < 45 then
    Result:=200 + (50 * Random(7))       { 200..500 }
  else if n < 82 then
    Result:=500 + (50 * Random(9))       { 500..900 }
  else if n < 96 then
    Result:=1000 + (100 * Random(5))     { 1000..1400 }
  else
    Result:=1500 + (100 * Random(6));    { 1500..2000 }
end;

procedure Togcvdispensarios_wayne2w.EmuProgramaProxVenta(
  const xPosCarga: Integer; const Inicial: Boolean);
var
  espera: Integer;
begin
  try
    if not SwModoEmulacion then
      Exit;
    if not (xPosCarga in [1..MaxPosCarga]) then
      Exit;

    if UpperCase(Trim(TPosCarga[xPosCarga].ModoOpera)) = 'PREPAGO' then begin
      EmuPos[xPosCarga].HoraProxVenta:=0;
      Exit;
    end;

    if Inicial then
      espera:=10 + Random(80)
    else
      espera:=EmuEsperaProxVentaSeg(xPosCarga);

    EmuPos[xPosCarga].HoraProxVenta:=IncSecond(Now, espera);
  except
    on e:Exception do
      AgregaLog('Error EmuProgramaProxVenta: '+e.Message);
  end;
end;

procedure Togcvdispensarios_wayne2w.EmuConfiguraVenta(const xPosCarga,
  xComb, xPresetTipo: Integer; const xPresetMonto: Real;
  const xVentaFicticia: Boolean);
var
  xp, xCombVenta: Integer;
  xPrecio: Real;
begin
  try
    if not (xPosCarga in [1..MaxPosCarga]) then
      Exit;

    with TPosCarga[xPosCarga] do begin
      if NoComb <= 0 then
        Exit;

      xp:=PosicionDeCombustible(xPosCarga, xComb);
      if xp <= 0 then begin
        xp:=1;
        xCombVenta:=TComb[1];
      end
      else
        xCombVenta:=xComb;

      xPrecio:=EmuPrecioVenta(xPosCarga, xCombVenta);

      HoraOcc:=Now;
      EstatusAnt:=Estatus;
      Estatus:=9;
      SwPreset:=True;
      SwPreset2:=True;
      SwLeeVenta:=False;
      SwStatusFV:=False;
      SwLecturaFinalPendiente:=False;
      SwCargando:=False;
      swdesp:=False;
      PosPreset:=xp;
      TipoPreset:=xPresetTipo;
      ValorPreset:=xPresetMonto;
      PosActual:=xp;
      EsperaFinVenta:=0;
      Importe:=0;
      Volumen:=0;
      Precio:=xPrecio;
      MontoPreset:='$ '+FormatoMoneda(xPresetMonto);

      EmuPos[xPosCarga].PresetMonto:=xPresetMonto;
      EmuPos[xPosCarga].PresetTipo:=xPresetTipo;
      EmuPos[xPosCarga].CombVenta:=xCombVenta;
      EmuPos[xPosCarga].PrecioVenta:=xPrecio;
      EmuPos[xPosCarga].FlujoLps:=0.35 + Random * 0.25;
      EmuPos[xPosCarga].HoraTransic:=Now;
      EmuPos[xPosCarga].HoraUltTick:=Now;
      EmuPos[xPosCarga].HoraProxVenta:=0;
      EmuPos[xPosCarga].VentaFicticia:=xVentaFicticia;

      ActualizaCampoJSON(xPosCarga,'Estatus',9);
      ActualizaCampoJSON(xPosCarga,'Combustible',xCombVenta);
      ActualizaCampoJSON(xPosCarga,'Manguera',TMang[xp]);
      ActualizaCampoJSON(xPosCarga,'Importe',0);
      ActualizaCampoJSON(xPosCarga,'Volumen',0);
      ActualizaCampoJSON(xPosCarga,'Precio',xPrecio);
    end;
  except
    on e:Exception do
      AgregaLog('Error EmuConfiguraVenta: '+e.Message);
  end;
end;

procedure Togcvdispensarios_wayne2w.EmuIniciaVentaFicticia(
  const xPosCarga: Integer);
var
  xComb: Integer;
  xImporte: Real;
begin
  try
    if not (xPosCarga in [1..MaxPosCarga]) then
      Exit;
    if UpperCase(Trim(TPosCarga[xPosCarga].ModoOpera)) = 'PREPAGO' then
      Exit;
    if not (TPosCarga[xPosCarga].Estatus in [1,5]) then
      Exit;
    if TPosCarga[xPosCarga].SwDesHabil then
      Exit;
    if TPosCarga[xPosCarga].NoComb <= 0 then begin
      EmuProgramaProxVenta(xPosCarga, False);
      Exit;
    end;

    xComb:=EmuCombustibleAleatorio(xPosCarga);
    xImporte:=EmuImporteVentaFicticia;
    EmuConfiguraVenta(xPosCarga, xComb, 1, xImporte, True);

    AgregaLog('EMU AUTO Pos '+IntToStr(xPosCarga)+': venta ficticia $'+
      FormatFloat('0.00',xImporte)+' Comb:'+IntToStr(EmuPos[xPosCarga].CombVenta)+
      ' Precio:'+FormatFloat('0.00',EmuPos[xPosCarga].PrecioVenta));
  except
    on e:Exception do
      AgregaLog('Error EmuIniciaVentaFicticia: '+e.Message);
  end;
end;

{==============================================================================
  AvanzaEmulacion - Simula el ciclo de dispensarios sin puerto serial
  =============================================================================
  Llamado desde Timer1Timer cuando SwModoEmulacion=True.
  Itera cada posicion y simula las transiciones de estado:
    Estatus 9 (Autorizada)  -> 2s -> Estatus 2 (Despachando)
    Estatus 2 (Despachando) -> avanza importe/volumen -> Estatus 3 al completar
    Estatus 3 (Fin Venta)   -> 3s -> Estatus 1 (Inactivo) si EsperaFinVenta=0
    Estatus 8 (Detenida)    -> no avanza, espera REANUDAR
  Actualiza el JSON para que UDISBRIDGE vea los cambios.
==============================================================================}

procedure Togcvdispensarios_wayne2w.AvanzaEmulacion;
var
  i, xp: integer;
  segs, deltaLts, deltaImp, xvol: Real;
begin
  try
    for i:=1 to MaxPosCarga do begin
      if not TPosCarga[i].SwRecibida then
        Continue;
      with TPosCarga[i] do begin
        if SwDeshabil then Continue;

        { Generar ventas ficticias solo en modo emulacion y solo cuando
          la posicion NO trabaja en prepago. }
        if (Estatus in [1,5]) and
           (UpperCase(Trim(ModoOpera)) <> 'PREPAGO') then begin
          if EmuPos[i].HoraProxVenta = 0 then
            EmuProgramaProxVenta(i, False)
          else if Now >= EmuPos[i].HoraProxVenta then
            EmuIniciaVentaFicticia(i);
        end;

        case Estatus of
          9: begin
            { Autorizada -> esperar 2 segundos, luego despachar }
            segs:=SecondSpan(Now, EmuPos[i].HoraTransic);
            if segs >= 2 then begin
              EstatusAnt:=Estatus;
              Estatus:=2;
              SwCargando:=True;
              swdesp:=true;
              Importe:=0;
              Volumen:=0;
              Precio:=EmuPrecioVenta(i, EmuPos[i].CombVenta);
              EmuPos[i].PrecioVenta:=Precio;
              EmuPos[i].HoraUltTick:=Now;
              EmuPos[i].HoraTransic:=Now;
              ActualizaCampoJSON(i,'Estatus',2);
              ActualizaCampoJSON(i,'Importe',0);
              ActualizaCampoJSON(i,'Volumen',0);
              ActualizaCampoJSON(i,'Precio',Precio);
              AgregaLog('EMU Pos '+IntToStr(i)+': Autorizada -> Despachando');
            end;
          end;

          2: begin
            { Despachando -> avanzar volumen e importe }
            segs:=SecondSpan(Now, EmuPos[i].HoraUltTick);
            if segs >= 0.5 then begin
              EmuPos[i].HoraUltTick:=Now;
              deltaLts:=EmuPos[i].FlujoLps * segs;

              if EmuPos[i].PrecioVenta > 0 then begin
                deltaImp:=deltaLts * EmuPos[i].PrecioVenta;

                { Verificar si se alcanzo el preset }
                if EmuPos[i].PresetTipo = 1 then begin
                  { Preset por importe }
                  if (Importe + deltaImp) >= EmuPos[i].PresetMonto then begin
                    deltaImp:=EmuPos[i].PresetMonto - Importe;
                    if EmuPos[i].PrecioVenta > 0 then
                      deltaLts:=deltaImp / EmuPos[i].PrecioVenta;
                  end;
                end
                else if EmuPos[i].PresetTipo = 2 then begin
                  { Preset por litros }
                  if (Volumen + deltaLts) >= EmuPos[i].PresetMonto then begin
                    deltaLts:=EmuPos[i].PresetMonto - Volumen;
                    deltaImp:=deltaLts * EmuPos[i].PrecioVenta;
                  end;
                end;

                Importe:=Importe + deltaImp;
                Volumen:=Volumen + deltaLts;
                Precio:=EmuPos[i].PrecioVenta;

                ActualizaCampoJSON(i,'Importe',Importe);
                ActualizaCampoJSON(i,'Volumen',Volumen);

                { Verificar si se completo la venta }
                if EmuPos[i].PresetMonto > 0 then begin
                  if ((EmuPos[i].PresetTipo = 1) and (Importe >= EmuPos[i].PresetMonto - 0.01)) or
                     ((EmuPos[i].PresetTipo = 2) and (Volumen >= EmuPos[i].PresetMonto - 0.001)) then begin
                    { Fin de despacho }
                    EstatusAnt:=Estatus;
                    Estatus:=3;
                    SwCargando:=False;
                    swdesp:=false;
                    SwLeeVenta:=true;
                    SwStatusFV:=true;
                    HoraOcc:=Now;
                    MangActual:=TMang[PosActual];
                    CombActual:=EmuPos[i].CombVenta;
                    EmuPos[i].HoraTransic:=Now;
                    { Avanzar totalizadores }
                    if PosActual in [1..MCxP] then begin
                      TotalLitros[PosActual]:=TotalLitros[PosActual] + Volumen;
                      ApplyTotalLitrosToJSON(i, TotalLitros);
                    end;
                    ActualizaCampoJSON(i,'Estatus',3);
                    ActualizaCampoJSON(i,'HoraOcc',FormatDateTime('yyyy-mm-dd',HoraOcc)+'T'+FormatDateTime('hh:nn',HoraOcc));
                    AgregaLog('EMU Pos '+IntToStr(i)+': Despacho completo $'+
                      FormatFloat('0.00',Importe)+' / '+FormatFloat('0.000',Volumen)+' lts');
                  end;
                end;
              end;
            end;
          end;

          3: begin
            { Fin de Venta -> esperar 3 segundos, luego inactivo }
            segs:=SecondSpan(Now, EmuPos[i].HoraTransic);
            if (EsperaFinVenta = 0) and (segs >= 3) then begin
              EstatusAnt:=Estatus;
              Estatus:=1;
              SwCargando:=False;
              SwLecturaFinalPendiente:=False;
              SwPreset:=False;
              SwPreset2:=False;
              SwLeeVenta:=False;
              SwStatusFV:=False;
              EmuPos[i].PresetMonto:=0;
              EmuPos[i].PresetTipo:=0;
              EmuPos[i].VentaFicticia:=False;
              EmuPos[i].HoraTransic:=Now;
              if UpperCase(Trim(ModoOpera)) <> 'PREPAGO' then
                EmuProgramaProxVenta(i, False)
              else
                EmuPos[i].HoraProxVenta:=0;
              ActualizaCampoJSON(i,'Estatus',1);
              AgregaLog('EMU Pos '+IntToStr(i)+': Fin de Venta -> Inactivo');
            end;
          end;

          8: begin
            { Detenida - no avanza, espera comando REANUDAR }
          end;
        end; { case Estatus }
      end; { with TPosCarga }
    end; { for i }
  except
    on e:Exception do
      AgregaLog('Error AvanzaEmulacion: '+e.Message);
  end;
end;

end.
