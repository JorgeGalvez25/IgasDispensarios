unit UIGASBENNETT;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, SvcMgr, Dialogs,
  IniFiles, ScktComp, ULIBGRAL, uLkJSON, CRCs, Variants, ExtCtrls, OoMisc,
  AdPort, IdHashMessageDigest, IdHash, ActiveX, ComObj, LbCipher, LbString;

  const
    MCxP=4;

type
  Togcvdispensarios_bennett = class(TService)
    pSerial: TApdComPort;
    Timer1: TTimer;
    ClientSocket1: TClientSocket;
    Timer2: TTimer;
    procedure ServiceExecute(Sender: TService);
    procedure pSerialTriggerAvail(CP: TObject; Count: Word);
    procedure Timer1Timer(Sender: TObject);
    procedure ClientSocket1Connect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Disconnect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Read(Sender: TObject; Socket: TCustomWinSocket);
    procedure Timer2Timer(Sender: TObject);
  private
    { Private declarations }
    ContadorAlarma:integer;
    LineaBuff,
    LineaTimer,
    Linea:string;
    SwBcc,
    SwEspera,
    swcierrabd,
    FinLinea:boolean;
    ContEspera,
    ContEsperaPaso2,
    ContEsperaPaso3,
    NumPaso,
    PosicionActual:integer;
    SoportaSeleccionProducto,
    Bennett8Digitos:string;
    BennetReintentosPreset:Integer;
    UltimoStatus:string;
    SnPosCarga:integer;
    SnImporte,SnLitros:real;
    MaxPosCarga:integer;
    MaxPosCargaActiva:integer;
    SegundosFinv:Integer;
    MapCombs:string;
    conectado, respJson:Boolean;
    rootJSON : TlkJSONbase;
    GSentinelKey : string;
    socketResponse : TCustomWinSocket;
  public
    ListaLog:TStringList;
    ListaLogPetRes:TStringList;
    ListaComandos:TStringList;
    rutaLog:string;
    licencia:string;
    detenido:Boolean;
    estado:Integer;
  // CONTROL TRAFICO COMANDOS
    ListaCmnd    :TStrings;
    LinCmnd      :string;
    CharCmnd     :char;
    SwEsperaRsp  :boolean;
    ContEsperaRsp:integer;
    FolioCmnd   :integer;
    horaLog, horaAct:TDateTime;
    minutosLog:Integer;
    xTurnoSocket:Integer;

    function GetServiceController: TServiceController; override;
    procedure AgregaLog(lin:string);
    procedure AgregaLogPetRes(lin: string);
    procedure IniciaPrecios(folio:Integer; msj:string);
    function AgregaPosCarga(posiciones: TlkJSONbase):string;
    procedure Responder(resp:string);
    function FechaHoraExtToStr(FechaHora:TDateTime):String;
    procedure ComandoConsola(ss:string);
    procedure ComandoConsolaBuff(ss:string;swinicio:boolean);
    procedure IniciarPrecios;
    function CalculaBCC(ss:string):char;
    function CRC16(Data: AnsiString): AnsiString;
    function MD5(const usuario: string): string;    
    procedure ProcesaLinea;
    procedure EnviaPreset(var rsp:string;xcomb:integer);
    function CombustibleEnPosicion(xpos,xposcarga:integer):integer;
    function MangueraEnPosicion(xpos,xposcarga:integer):integer;
    function EjecutaComando(xCmnd:string):integer;
    function ResultadoComando(xFolio:integer):string;
    function ValidaCifra(xvalor:real;xenteros,xdecimales:byte):string;
    function PosicionDeCombustible(xpos,xcomb:integer):integer;
    function PosRegistrada(xpos:integer):boolean;
    
    procedure Inicializar(folio:Integer; msj:string);
    procedure LiberaInicializacion;
    procedure Parametros(folio:Integer; json:string);
    procedure Login(folio:Integer; mensaje:string);
    procedure Logout(folio:Integer);
    procedure Iniciar(folio:Integer);
    procedure Detener(folio:Integer);
    function ObtenerEstado: string;
    procedure GuardarLog(folio:Integer);
    procedure GuardarLogPetRes(folio:Integer);
    procedure ObtenerLog(folio:Integer; r:Integer);
    procedure ObtenerLogPetRes(folio:Integer; r:Integer);
    procedure AutorizarVenta(folio:Integer; msj:string);
    procedure RespuestaComando(folio:Integer; msj:string);
    procedure DetenerVenta(folio:Integer; msj:string);
    procedure ReanudarVenta(folio:Integer; msj:string);
    procedure ActivaModoPrepago(folio:Integer; msj:string);
    procedure Bloquear(folio:Integer; msj:string);
    procedure Desbloquear(folio:Integer; msj:string);
    procedure DesactivaModoPrepago(folio:Integer; msj:string);
    procedure FinVenta(folio:Integer; msj:string);
    function TransaccionPosCarga(msj:string): string;
    function IniciaPSerial(datosPuerto:string):string;
    function EstadoPosiciones(msj: string):string;
    procedure TotalesBomba(folio:Integer; msj: string);
    procedure Shutdown(folio:Integer);
    procedure Terminar(folio:Integer);
    procedure GuardaLogComandos;
    function Encrypt(data,key3DES:string):string;
    function Decrypt(data,key3DES:string):string;
    function NoElemStrEnter(xstr:string):word;
    function ExtraeElemStrEnter(xstr:string;ind:word):string;   
    
    procedure ActualizaCampoJSON(xpos:Integer; campo:string; valor:Variant);
    procedure AddPeticionJSON(const aFolio: Integer; const aResultado : string);
    procedure SetEstadoJSON(const AEstado: Integer);
    procedure ApplyTotalLitrosToJSON(const xpos: Integer; const TotalLitros: array of Real);
    
    { Public declarations }
  end;

type
     tiposcarga = record
       estatus  :integer;
       descestat:string[20];
       importe,
       volumen,
       precio   :real;
       impopreset:real;
       PosActual:integer; // Posicion del combustible en proceso: 1..NoComb
       estatusant:integer;
       NoComb   :integer; // Cuantos combustibles hay en la posicion
       TComb    :array[1..MCxP] of integer; // Claves de los combustibles
       TCombx   :array[1..MCxP] of integer;
       TPos     :array[1..MCxP] of integer;
       TotalLitros  :array[1..MCxP] of real;
       TMang    :array[1..MCxP] of integer;
       SwDesp,SwA,SwPrec   :boolean;
       HoraFinv,
       Hora,
       HoraOcc      :TDateTime;
       SwInicio,
       SwInicio2    :boolean;
       SwCargaTotales:boolean;
       IntentosTotales:byte;
       ActualizarPrecio:Boolean;
       swcargando,
       SwActivo,
       SwCmndF,
       SwDesHabilitado,
       SwOcc,SwCmndB  :boolean;
       ModoOpera    :string[8];
       ContPreset,
       ContOcc,
       StCero       :integer;
       TipoPago     :integer;
       FinVenta     :integer;
       PresetComb,
       PresetImpoN:integer;
       PresetImpo:real;
       SwPresetHora:boolean;
       PresetHora:TDateTime;
       Bloqueda:Boolean;
       CombActual:Integer;
       MangActual:Integer;
       HoraTotales:TDateTime;
       SwTotalesLeidos:boolean; // totales en memoria sin despacho posterior
       SwRegistrada:Boolean; // True si la posicion fue enviada en INITIALIZE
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

const idSTX = #2;
      idETX = #3;
      idACK = #6;
      idNAK = #21;
      MaximoDePosiciones = 32;
      NivelPrecioContado='1';
      NivelPrecioCredito='2';
      MaxEsperaRsp=4;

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
  ogcvdispensarios_bennett: Togcvdispensarios_bennett;
  TPosCarga:array[1..100] of tiposcarga;
  TabCmnd  :array[1..200] of RegCmnd;
  LPrecios  :array[1..4] of Double;
  AvanceBar:integer;
  SwAplicaCmnd,
  PreciosInicio,
  SwSolOk:boolean;
  ContDA,
  StErrSol:integer;
  ruta_db:string;
  // CONTROL TRAFICO COMANDOS
  ListaCmnd    :TStrings;
  LinCmnd      :string;
  CharCmnd     :char;
  SwEsperaRsp  :boolean;
  ContEsperaRsp:integer;
  NumPaso      :integer;
  LinEstado    :string;
  LinEstadoGen :string;
  Token        :string;

implementation

uses StrUtils, TypInfo, DateUtils, Math, UVersionModulo;

{$R *.DFM}

procedure ServiceController(CtrlCode: DWord); stdcall;
begin
  ogcvdispensarios_bennett.Controller(CtrlCode);
end;

function Togcvdispensarios_bennett.GetServiceController: TServiceController;
begin
  Result := ServiceController;
end;

procedure Togcvdispensarios_bennett.ServiceExecute(Sender: TService);
var
  config:TIniFile;
begin
  try
    config:= TIniFile.Create(ExtractFilePath(ParamStr(0)) +'PDISPENSARIOS.ini');
    rutaLog:=config.ReadString('CONF','RutaLog','C:\ImagenCo');

    ClientSocket1.Host:=ExtraeElemStrSep(config.ReadString('CONF','ServidorSocket','127.0.0.1:1004'), 1, ':');
    ClientSocket1.Port:=StrToInt(ExtraeElemStrSep(config.ReadString('CONF','ServidorSocket','127.0.0.1:1004'), 2, ':'));
    
    licencia:=config.ReadString('CONF','Licencia','');
    minutosLog:=StrToInt(config.ReadString('CONF','MinutosLog','0'));
    MapCombs:=config.ReadString('CONF','MapeoCombustibles','');
    GSentinelKey:=config.ReadString('CONF','Licencia','');
    ContadorAlarma:=0;
    ListaCmnd:=TStringList.Create;
    SwEsperaRsp:=false;

    conectado:=False;
    ClientSocket1.Active:=True;
    
    detenido:=True;
    estado:=-1;
    SegundosFinv:=30;
    horaLog:=Now;
    horaAct:=Now;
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

procedure Togcvdispensarios_bennett.ClientSocket1Connect(Sender: TObject;
  Socket: TCustomWinSocket);
begin
  conectado:=True;
  horaAct:=Now;
end;

procedure Togcvdispensarios_bennett.ClientSocket1Disconnect(Sender: TObject;
  Socket: TCustomWinSocket);
begin
  conectado:=False;
  socketResponse:=nil;
  Timer1.Enabled:=False;
  Timer2.Enabled:=True;
end;

procedure Togcvdispensarios_bennett.ClientSocket1Read(Sender: TObject;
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
          Inicializar(folio, parametro);
        PARAMETERS_e:
          Parametros(folio, parametro);
        LOGIN_e:
          Login(folio, parametro);
        LOGOUT_e:
          Logout(folio);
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

procedure Togcvdispensarios_bennett.Responder(resp:string);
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
      AgregaLog('Se perdio comunicacion con Bridge Responder: '+e.Message);
      GuardarLog(0);
      conectado:=False;
      socketResponse:=nil;
      try
        ClientSocket1.Active:=False;
      except
      end;
      Timer1.Enabled:=False;
      Timer2.Enabled:=True;
      AgregaLogPetRes('False|Excepcion: '+e.Message+'|');
      GuardarLogPetRes(0);
    end;
  end;
end;

procedure Togcvdispensarios_bennett.AddPeticionJSON(const aFolio: Integer;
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

procedure Togcvdispensarios_bennett.ActualizaCampoJSON(xpos: Integer;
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
  except
    on e:Exception do begin
      AgregaLog('Error ActualizaCampoJSON: '+e.Message+'|');
      GuardarLog(0);
    end;
  end;
end;

procedure Togcvdispensarios_bennett.ApplyTotalLitrosToJSON(
  const xpos: Integer; const TotalLitros: array of Real);
var
  posCargaList : TlkJSONlist;
  hosesList    : TlkJSONlist;
  posObj       : TlkJSONobject;
  hoseObj      : TlkJSONobject;
  totalNode    : TlkJSONbase;
  hoseIdx      : Integer;
  i            : Integer;
begin
  if rootJSON = nil then Exit;

  posCargaList := rootJSON.Field['PosCarga'] as TlkJSONlist;
  if posCargaList = nil then Exit;

  posObj := nil;
  for i := 0 to posCargaList.Count - 1 do
  begin
    if TlkJSONObject(posCargaList.Child[i]).Field['DispenserId'].Value = xpos then
    begin
      posObj := TlkJSONObject(posCargaList.Child[i]);
      Break;
    end;
  end;

  if posObj = nil then Exit;

  hosesList := posObj.Field['Hoses'] as TlkJSONlist;
  if hosesList = nil then Exit;

  for hoseIdx := 0 to hosesList.Count - 1 do
  begin
    if hoseIdx > High(TotalLitros) then Break;

    hoseObj := TlkJSONObject(hosesList.Child[hoseIdx]);

    totalNode := hoseObj.Field['Total'];
    if totalNode <> nil then
      totalNode.Value := TotalLitros[hoseIdx];
  end;
end;

procedure Togcvdispensarios_bennett.SetEstadoJSON(const AEstado: Integer);
var
  estadoNode: TlkJSONbase;
begin
  estadoNode := rootJSON.Field['Estado'];

  if Assigned(estadoNode) then
    estadoNode.Value := AEstado
  else
    TlkJSONObject(rootJSON).Add('Estado', TlkJSONnumber.Generate(AEstado));
end;

procedure Togcvdispensarios_bennett.Timer2Timer(Sender: TObject);
var
  i:Integer;
begin
  try
    try
      Timer2.Enabled:=False;
      if not conectado then begin
        socketResponse:=nil;
        try
          ClientSocket1.Active:=False;
        except
        end;
        Sleep(500);
        ClientSocket1.Active:=True;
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
    Timer2.Enabled := (not conectado) or (estado<=0);
  end;
end;

procedure Togcvdispensarios_bennett.AgregaLog(lin: string);
var lin2:string;
    i:integer;
begin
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
end;

procedure Togcvdispensarios_bennett.AgregaLogPetRes(lin: string);
var lin2:string;
    i:integer;
begin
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
end;

function Togcvdispensarios_bennett.IniciaPSerial(datosPuerto:string): string;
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

procedure Togcvdispensarios_bennett.IniciaPrecios(folio:Integer; msj: string);
var
  ss:string;
  precioComb:Double;
  xpos,i:Integer;
begin
  try
    for xpos:=1 to MaxPosCargaActiva do begin
      with TPosCarga[xpos] do if (xpos<=MaximoDePosiciones)and(SwRegistrada) then begin
        for i:=1 to NoComb do begin
          precioComb:=StrToFloatDef(ExtraeElemStrSep(msj,TComb[i],'|'),-1);
          if precioComb=-1 then begin
            AddPeticionJSON(folio, 'False|El precio '+IntToStr(i)+' es incorrecto|');
            Exit;
          end;
          if precioComb<=0 then
            Continue;
          LPrecios[TComb[i]]:=precioComb;
          // precio contado
          ss:='U'+IntToClaveNum(xpos,2)+NivelPrecioContado+IntToStr(TPos[i])+FiltraStrNum(FormatoNumeroSinComas(precioComb,5,2));
          ComandoConsolaBuff(ss,false);
          // precio credito
          ss:='U'+IntToClaveNum(xpos,2)+NivelPrecioCredito+IntToStr(TPos[i])+FiltraStrNum(FormatoNumeroSinComas(precioComb,5,2));
          ComandoConsolaBuff(ss,false);
        end;
      end;
    end;
    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

function Togcvdispensarios_bennett.AgregaPosCarga(posiciones: TlkJSONbase): string;
var
  i,j,k,xpos,xcomb:integer;
  existe:boolean;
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
    MaxPosCarga:=0;

    for i:=1 to 100 do with TPosCarga[i] do begin
      estatus:=-1;
      estatusant:=-1;
      NoComb:=0;
      SwInicio:=true;
      SwInicio2:=true;
      ContPreset:=0;
      ActualizarPrecio:=false;
      importe:=0;
      impopreset:=0;
      volumen:=0;
      precio:=0;
      for j:=1 to MCxP do
        TotalLitros[j]:=0;
      SwCargando:=false;
      SwCargaTotales:=true;
      IntentosTotales:=0;
      SwDeshabilitado:=false;
      SwCmndF:=false;
      SwActivo:=false;
      StCero:=0;
      tipopago:=0;
      finventa:=0;
      SwOCC:=false;
      ContOcc:=0;
      PresetImpo:=0;
      PresetImpoN:=0;
      PresetComb:=0;
      SwPresetHora:=false;
      HoraTotales:=0;
      SwTotalesLeidos:=false;
      HoraOcc:=0;
      SwRegistrada:=false;
      ModoOpera:='Prepago';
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
      if (xpos<1)or(xpos>MaximoDePosiciones) then begin
        Result:='False|DispenserId '+IntToStr(xpos)+' fuera de rango|';
        Exit;
      end;
      TPosCarga[xpos].SwRegistrada:=true;
      if xpos>MaxPosCarga then
        MaxPosCarga:=xpos;
        
      with TPosCarga[xpos] do begin
        SwDesp:=false;
        SwA:=false;
        SwPrec:=false;
        existe:=false;
        ModoOpera:='Prepago'; 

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
          if MapCombs<>'' then
            xcomb:=StrToInt(ExtraeElemStrSep(ExtraeElemStrSep(MapCombs,xpos,';'),mangueras.Child[j].Field['HoseId'].Value,','))
          else
            xcomb:=mangueras.Child[j].Field['ProductId'].Value;
          for k:=1 to NoComb do
            if TCombx[k]=xcomb then
              existe:=true;
          if not existe then begin
            inc(NoComb);
            TComb[NoComb]:=mangueras.Child[j].Field['ProductId'].Value;;
            TCombx[NoComb]:=xcomb;
            if mangueras.Child[j].Field['HoseId'].Value=3 then begin
              TMang[NoComb]:=4;
              TPos[NoComb]:=4;
            end
            else begin
              TMang[NoComb]:=mangueras.Child[j].Field['HoseId'].Value;
              TPos[NoComb]:=mangueras.Child[j].Field['HoseId'].Value;
            end;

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
    
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

function Togcvdispensarios_bennett.FechaHoraExtToStr(FechaHora: TDateTime): String;
begin
  result:=FechaPaq(FechaHora)+' '+FormatDatetime('hh:mm:ss.zzz',FechaHora);
end;

procedure Togcvdispensarios_bennett.ComandoConsolaBuff(ss:string;swinicio:boolean);
begin
  if (ListaCmnd.Count=0)and(not SwEsperaRsp) then
    ComandoConsola(ss)
  else begin
    if swinicio then begin
      ListaCmnd.Insert(0,ss);
    end
    else
      ListaCmnd.Add(ss);
  end;
end;

procedure Togcvdispensarios_bennett.ComandoConsola(ss:string);
var s1:string;
    cc:char;
    i:integer;
begin
  LinCmnd:=ss;
  CharCmnd:=LinCmnd[1];
  SwEsperaRsp:=true;
  ContEsperaRsp:=0;
  inc(ContadorAlarma);
  if ContadorAlarma>10 then begin
    LinEstadoGen:=CadenaStr(length(LinEstadoGen),'0');
    for i:=1 to MaximoDePosiciones do
      TPosCarga[i].SwTotalesLeidos:=false;
  end;
  Timer1.Enabled:=false;
  try
    LineaBuff:='';
    cc:=CalculaBCC(ss+#3);
    s1:=#2+ss+#3+CC;
    if pSerial.OutBuffFree >= Length(S1) then begin
      AgregaLog('E '+s1);
      if pSerial.Open then
        pSerial.PutString(S1);
    end;
  finally
    Timer1.Enabled:=true;
  end;
end;

function Togcvdispensarios_bennett.CalculaBCC(ss:string):char;
var i,n,m:integer;
begin
  n:=0;
  for i:=1 to length(ss) do
    n:=n+ord(ss[i]);
  m:=(n)mod(256);
  result:=char(256-m);
end;

procedure Togcvdispensarios_bennett.pSerialTriggerAvail(CP: TObject; Count: Word);
var I:Word;
    C:Char;
begin
  ContadorAlarma:=0;
  Timer1.Enabled:=false;
  try
    for I := 1 to Count do begin
      C:=pSerial.GetChar;
      LineaBuff:=LineaBuff+C;
    end;
    while (not FinLinea)and(Length(LineaBuff)>0) do begin
      c:=LineaBuff[1];
      delete(LineaBuff,1,1);
      Linea:=Linea+C;
      if SwBcc then begin
        FinLinea:=true;
      end;
      if C=idETX then begin
        SwBcc:=true;
      end;
      if (C=idACK)or(c=idNAK) then
        FinLinea:=true;
    end;
    if FinLinea then begin
      LineaTimer:=Linea;
      AgregaLog('R '+LineaTimer);
      Linea:='';
      SwBcc:=false;
      FinLinea:=false;
      ProcesaLinea;
      LineaTimer:='';
      SwEspera:=false;
    end
    else SwEspera:=true;
  finally
    Timer1.Enabled:=true;
  end;
end;


procedure Togcvdispensarios_bennett.ProcesaLinea;
label uno;
var lin,ss,ss2,rsp,rsp2,
    descrsp,xestado,xmodo,
    xdisp2,xmodo2,xestado2,
    sslin           :string;
    simp,spre,sval  :string[20];
    claveCmnd:Integer;
    k:Integer;
    i,j,xpos,ii     :integer;
    XMANG,XCTE,XVEHI,
    xp,xpr,xcomb,xfolio:integer;
    xLista:TStrings;
    ximporte,
    ximpo,xdif,
    xprecio,xvol    :real;
    swerr           :boolean;
    totlts:array[1..4] of real;
begin
  try
    Inc(xTurnoSocket);
    if xTurnoSocket>3 then
      xTurnoSocket:=1;
      
    if (minutosLog>0) and (MinutesBetween(Now,horaLog)>=minutosLog) then begin
      horaLog:=Now;
      GuardarLog(0);
    end;
    if (LineaTimer='') then
      exit;
    SwEsperaRsp:=false;
    ContEsperaRsp:=0;
    if length(LineaTimer)>2 then begin
      while (LineaTimer[1]<>idSTX)and(length(LineaTimer)>2) do
        delete(LineaTimer,1,1);
      lin:=copy(lineaTimer,2,length(lineatimer)-2);
    end
    else
      lin:=LineaTimer;
    LineaTimer:='';
    if lin='' then
      exit;
    case lin[1] of
     'B':begin // pide estatus de todas las bombas
           NumPaso:=1;
           ContEspera:=0;
           UltimoStatus:=LineaTimer;
           sslin:=copy(lin,4,length(lin)-3);
           MaxPosCargaActiva:=(length(sslin))div(2);
           if MaxPosCargaActiva>MaxPosCarga then
             MaxPosCargaActiva:=MaxPosCarga;
           if PreciosInicio then
             IniciarPrecios;           
           for xpos:=1 to MaxPosCargaActiva do begin
             with TPosCarga[xpos] do begin
               if not SwRegistrada then begin // hueco: posicion no configurada
                 estatus:=0;
                 estatusant:=0;
                 Continue;
               end;
               SwCmndB:=true;
               PosActual:=StrToIntDef(sslin[xpos*2-1],0);
               if PosActual=0 then
                 PosActual:=1;
               if estatusant<>estatus then begin
                 //SwPreset:=false;
                 SwA:=true; //CAMBIO
               end;
               estatusant:=estatus;
               estatus:=StrToIntDef(sslin[xpos*2],0);
               
               if (estatus=0)and(stcero<=3) then begin
                 inc(stcero);
                 estatus:=estatusant;
               end
               else stcero:=0;
               //Mensaje:='Pos = '+inttostr(posactual);
               if (estatus=0)and(SwActivo) then begin
                 if (estatusant in [1..10]) then
                   ContDA:=0
                 else
                   inc(ContDA);
                 if ContDA=5 then begin
                   SwActivo:=false;
                 end;
               end
               else if (estatus in [1..10])and(not SwActivo) then begin
                 SwActivo:=true;
               end;
               case estatus of
                 0:begin
                     descestat:='---';
                     SwTotalesLeidos:=false;
                   end;
                 1:begin
                     descestat:='Inactivo';
                     swcargando:=false;
                     if swprec then
                       swprec:=false;
                     if estatusant<>1 then begin
                       SwPresetHora:=false;
                       //SwArosMag:=false;
                       //PosAutorizada:=0;
                       FinVenta:=0;
                       TipoPago:=0;
                       SwOcc:=false;
                       ContOcc:=0;
                       PresetImpo:=0;
                       PresetImpoN:=0;
                       if SwCmndF then begin
                         ss:='F'+IntToClaveNum(xpos,2)+'9999';
                         ComandoConsolaBuff(ss,false);
                         SwCmndF:=false;
                       end;
                     end;
                   end;
                 2:begin
                     descestat:='Autorizado';
                   end;
                 3:begin
                     swcargando:=false;
                     descestat:='Pistola Levantada';
                     if (estatusant=4)and(PresetImpo>=0.01) then begin  // vuelve a autorizar
                       SnPosCarga:=xpos;
                       SnImporte:=PresetImpo;
                       inc(PresetImpoN);
                       if PresetImpoN<=3 then
                         estatus:=estatusant;
                       EnviaPreset(rsp,PresetComb);
                     end;
                   end;
                 4:begin
                     descestat:='Listo para Despachar';
                   end;
                 5:begin
                     descestat:='Despachando';
                     swcargando:=true;
                     SwTotalesLeidos:=false;
                   end;
                 6:begin
                     descestat:='Detenido';
                   end;
                 7:begin
                     descestat:='Fin de Venta';
                     if Estatus<>Estatusant then begin
                       HoraFinv:=Now;
                       SwTotalesLeidos:=false;
                     end;
                     if (Now-HoraFinv)>=(SegundosFinv*tmSegundo) then
                       ComandoConsolaBuff('J'+IntToClaveNum(xpos,2),false);
                   end;
                 8:descestat:='Venta Pendiente';
                 9:descestat:='Error';
               end;
             end;
           end;
           // Checa las posiciones que estan solicitando autorizacion
           for xpos:=1 to MaxPosCargaActiva do begin
             with TPosCarga[xpos] do if (xpos<=MaximoDePosiciones)and(SwRegistrada) then begin
               if contpreset>0 then
                 dec(contpreset);
               case Estatus of
                 1:if SwInicio then begin
                     ss:='K'+IntToClaveNum(xpos,2)+'1'; // Postpago
                     ComandoConsolaBuff(ss,false);
                     ss:='L'+IntToClaveNum(xpos,2)+NivelPrecioContado; // Nivel de Precios
                     ComandoConsolaBuff(ss,false);
                     ss:='E'+IntToClaveNum(xpos,2); // Desautorizar
                     ComandoConsolaBuff(ss,false);
                     SwInicio:=false;
                     //SwPrepago:=false;
                     //SwPreset:=false;
                   end;
                 3:if (not SwDesHabilitado)and(ModoOpera='Normal') then begin
                     if ContPreset<=0 then begin
                       FinVenta:=0;
                       ss:='S'+IntToClaveNum(xpos,2); // Autorizar
                       ComandoConsolaBuff(ss,false);
                       presetimpo:=0;presetimpon:=0;
                       SwInicio:=false;
                     end;
                   end;
               end;
             end;
           end;
         end;
     'A':begin // pide estatus de una bomba
           NumPaso:=2;
           xpos:=StrToIntDef(copy(lin,2,2),0);
           if (xpos>=1)and(xpos<=MaximoDePosiciones) then begin
             ContEsperaPaso2:=0;
             with TPosCarga[xpos] do begin
               try
                 swinicio2:=false;
                 volumen:=StrToFloat(copy(lin,5,6))/100;
                 simp:=copy(lin,11,6);
                 spre:=copy(lin,17,4);
                 importe:=StrToFloat(simp)/100;
                 precio:=StrToFloat(spre)/100;

                 // valida ventas mayores a 10000 pesos
                 ximpo:=volumen*precio;
                 xdif:=abs(ximpo-importe);
                 if xdif>=900 then begin
                   importe:=AjustaFloat(ximpo,2);
                 end;
                 // fin

                 xvol:=ajustafloat(dividefloat(importe,precio),3);
                 if abs(volumen-xvol)<0.05 then
                   volumen:=xvol;
                 if (Estatus in [7,8])and(swcargando) then begin
                   swcargando:=false;
                   swdesp:=true;
                 end;

                 ActualizaCampoJSON(xpos, 'Volumen', volumen);
                 ActualizaCampoJSON(xpos, 'Importe', importe);
                 ActualizaCampoJSON(xpos, 'Precio', precio);
               except
               end;
             end;
           end;
         end;
     '1':begin // pide estatus de una bomba
           NumPaso:=2;
           xpos:=StrToIntDef(copy(lin,2,2),0);
           if (xpos>=1)and(xpos<=MaximoDePosiciones) then begin
             ContEsperaPaso2:=0;
             with TPosCarga[xpos] do begin
               try
                 swinicio2:=false;
                 volumen:=StrToFloat(copy(lin,5,8))/100;
                 simp:=copy(lin,13,8);
                 spre:=copy(lin,21,5);
                 importe:=StrToFloat(simp)/100;
                 precio:=StrToFloat(spre)/100;
                 xvol:=ajustafloat(dividefloat(importe,precio),3);
                 if abs(volumen-xvol)<0.05 then
                   volumen:=xvol;
                 if (Estatus in [7,8])and(swcargando) then begin
                   swcargando:=false;
                   swdesp:=true;
                   AgregaLog('GUARDA VENTA Pos:'+inttostr(xpos)+' Estatus:'+inttostr(estatus)+' - ant:'+inttostr(estatusant));
                 end;
                 if (TPosCarga[xpos].finventa=0) then begin
                   if Estatus in [7,8] then begin
                     ss:='J'+IntToClaveNum(xpos,2); // Fin de Venta
                     ComandoConsola(ss);
                   end;
                 end;

                 ActualizaCampoJSON(xpos, 'Volumen', volumen);
                 ActualizaCampoJSON(xpos, 'Importe', importe);
                 ActualizaCampoJSON(xpos, 'Precio', precio);
               except
               end;
             end;
           end;
         end;
     'N':begin // totales de la bomba
           NumPaso:=3;
           xpos:=StrToIntDef(copy(lin,2,2),0);
           if (xpos>=1)and(xpos<=MaximoDePosiciones) then begin
             ContEsperaPaso3:=0;
             with TPosCarga[xpos] do begin
               SwCargaTotales:=false;
               IntentosTotales:=0;
               Totlts[1]:=StrToFloat(copy(lin,4,10))/1000;
               Totlts[2]:=StrToFloat(copy(lin,14,10))/1000;
               Totlts[3]:=StrToFloat(copy(lin,24,10))/1000;
               Totlts[4]:=StrToFloat(copy(lin,34,10))/1000;
               if (estatus=7) and (MangActual in [1..MCxP]) and (TPos[MangActual] in [1..4]) then
                 AgregaLog('Totales Fin de Venta Pos:'+IntToStr(xpos)+' Mang:'+IntToStr(MangActual)+
                           ' Vol:'+FormatFloat('0.000',volumen)+' TotalAnt:'+FormatFloat('0.000',TotalLitros[MangActual])+
                           ' TotalNvo:'+FormatFloat('0.000',TotLts[TPos[MangActual]]));
               for j:=1 to MCxP do
                 if TPos[j] in [1..4] then
                   TotalLitros[j]:=TotLts[TPos[j]];
               HoraTotales:=Now;
               SwTotalesLeidos:=estatus in [1,7];

               ApplyTotalLitrosToJSON(xpos, TotalLitros);
             end;
           end;
         end;
    end;
    if (ListaCmnd.Count>0)and(not SwEsperaRsp) then begin
      ss:=ListaCmnd[0];
      ListaCmnd.Delete(0);
      ComandoConsola(ss);
      exit;
    end;

    inc(NumPaso);
    PosicionActual:=0;
    
    // checa lecturas de dispensarios
    if NumPaso=2 then begin
      if PosicionActual<MaxPosCargaActiva then begin
        repeat
          Inc(PosicionActual);
          with TPosCarga[PosicionActual] do if NoComb>0 then begin
            if (estatus<>9)and(estatus<>estatusant)or(estatus>=5)or(SwA)or(swinicio2)or(swcargando) then begin
              SwA:=false;
              if Bennett8Digitos<>'Si' then
                ComandoConsolaBuff('A'+IntToClaveNum(PosicionActual,2),false)
              else
                ComandoConsolaBuff('1'+IntToClaveNum(PosicionActual,2),false);
            end;
          end;
        until (PosicionActual>=MaxPosCargaActiva);
      end;
      if not SwEsperaRsp then begin
        NumPaso:=3;
        PosicionActual:=0;
      end;
    end;
    // Lee Totales
    if NumPaso=3 then begin
      // GUARDA VALORES DE DISPENSARIOS CARGANDO
      try
        xestado2:='';xdisp2:='';xmodo2:='';
        try
          if MaximoDePosiciones<24 then begin
            xdisp2:=LinEstado;

            // leo modo de operacion al final de la linea
            xmodo2:=ExtraeElemStrSep(xdisp2,2,'&');
            if length(xmodo2)>MaximoDePosiciones then
              delete(xmodo2,1,MaximoDePosiciones)
            else xmodo2:='';

            // leo estados al principio de la linea
            ss:=ExtraeElemStrSep(xdisp2,1,'&');
            xestado2:=ExtraeElemStrSep(ss,1,'#');
            if xestado2<>'' then
              if xestado2[1]='D' then
                delete(xestado2,1,1);
            if length(xestado2)>MaximoDePosiciones then
              delete(xestado2,1,MaximoDePosiciones)
            else xestado2:='';

            // saco lecturas de cada posicion
            ii:=NoElemStrSep(ss,'#');
            xdisp2:='';
            for i:=2 to ii do begin
              ss2:=ExtraeElemStrSep(ss,i,'#');
              rsp:=ExtraeElemStrSep(ss2,1,'/');
              xpos:=strtointdef(rsp,0);
              if xpos>MaximoDePosiciones then
                xdisp2:=xdisp2+'#'+ss2;
            end;
          end;
        except
        end;
      except
      end;
      // FIN

      if not SwEsperaRsp then begin
        NumPaso:=4;
        PosicionActual:=0;
      end;
    end;

    lin:='';xestado:='';xmodo:='';
    for xpos:=1 to MaxPosCarga do with TPosCarga[xpos] do begin
      if not SwRegistrada then begin // hueco: mantiene alineada la cadena de estados
        xestado:=xestado+'0';
        xmodo:=xmodo+'P';
        Continue;
      end;
      xmodo:=xmodo+ModoOpera[1];
      if not SwDesHabilitado then begin
        case estatus of
          0:xestado:=xestado+'0'; // Sin Comunicacin
          1:xestado:=xestado+'1'; // Inactivo (Idle)
          5:xestado:=xestado+'2'; // Cargando (In Use)
          7:if not swcargando then
              xestado:=xestado+'3' // Fin de Carga (Used)
            else
              xestado:=xestado+'2';
          3,4:xestado:=xestado+'5'; // Llamando (Calling)
          2,8:xestado:=xestado+'9'; // Autorizado
          6:xestado:=xestado+'8'; // Detenido (Stoped)
          else xestado:=xestado+'0';
        end;
      end
      else xestado:=xestado+'7'; // Deshabilitado

      ActualizaCampoJSON(xpos, 'Estatus', Copy(xestado,xpos,1));

      xcomb:=CombustibleEnPosicion(xpos,PosActual);
      CombActual:=xcomb;
      MangActual:=MangueraEnPosicion(xpos,PosActual);

      ActualizaCampoJSON(xpos, 'Combustible', CombActual);
      ActualizaCampoJSON(xpos, 'Manguera', MangActual);
      
      ss:=inttoclavenum(xpos,2)+'/'+inttostr(xcomb);
      ss:=ss+'/'+FormatFloat('###0.##',volumen);
      ss:=ss+'/'+FormatFloat('#0.##',precio);
      ss:=ss+'/'+FormatFloat('####0.##',importe);
      lin:=lin+'#'+ss;
    end;
    if lin='' then
      lin:=xestado+xestado2+'#'
    else
      lin:=xestado+xestado2+lin;
    lin:=lin+xdisp2+'&'+xmodo+xmodo2;
    LinEstado:='D'+lin;
    LinEstadoGen:=xestado;

    if (NumPaso=4) then begin
      // Checa Comandos
      if swcierrabd then begin
        Esperamiliseg(300);
        swcierrabd:=false;
      end;
      for k:=1 to 200 do begin
        claveCmnd:=k;
        if (TabCmnd[claveCmnd].SwActivo)and(not TabCmnd[claveCmnd].SwResp) then begin
          SwAplicaCmnd:=true;
          ss:=ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,1,' ');
          AgregaLog(TabCmnd[claveCmnd].Comando);
          // ORDENA CARGA DE COMBUSTIBLE EN IMPORTE
          if ss='OCC' then begin     // OCC POSCARGA IMPORTE COMBUSTIBLE TIPOVENTA FINVENTA BOUCHER
            SnPosCarga:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            xpos:=SnPosCarga;
            rsp:='OK';
            if PosRegistrada(SnPosCarga) then begin
              if (TPosCarga[SnPosCarga].estatus in [1,3])or(TPosCarga[SnPosCarga].SwOCC) then begin
                // Valida que se haya aplicado el PRESET
                if TabCmnd[claveCmnd].SwNuevo then begin
                  TPosCarga[SnPosCarga].SwOCC:=false;
                  TabCmnd[claveCmnd].SwNuevo:=false;
                end;
                Swerr:=false;
                if (TPosCarga[SnPosCarga].SwOCC) then begin
                  if (TPosCarga[SnPosCarga].SwCmndB) then begin
                    if (TPosCarga[SnPosCarga].estatus in [1,3])and(TPosCarga[SnPosCarga].ContOCC>0) then begin
                      TPosCarga[SnPosCarga].SwOCC:=false;
                    end
                    else if (TPosCarga[SnPosCarga].estatus in [1,3])and(TPosCarga[SnPosCarga].ContOCC<=0) then begin
                      rsp:='Error al aplicar PRESET';
                      TPosCarga[SnPosCarga].SwOCC:=false;
                      TPosCarga[SnPosCarga].ContOCC:=0;
                      Swerr:=true;
                    end;
                  end
                  else SwAplicaCmnd:=false;
                end;
                if (TPosCarga[SnPosCarga].estatus in [1,3])and(not TPosCarga[SnPosCarga].SwOCC)and(not swerr) then begin
                  TPosCarga[SnPosCarga].SwOCC:=true;
                  TPosCarga[SnPosCarga].SwCmndB:=false;
                  TPosCarga[SnPosCarga].HoraOcc:=Now;
                  
                  if TPosCarga[SnPosCarga].ContOCC=0 then
                    TPosCarga[SnPosCarga].ContOCC:=BennetReintentosPreset
                  else begin
                    dec(TPosCarga[SnPosCarga].ContOCC);
                    esperamiliseg(500);
                  end;
                  SwAplicaCmnd:=false;
                  try
                    SnImporte:=StrToFLoat(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,3,' '));
                    rsp:=ValidaCifra(SnImporte,IfThen(UpperCase(Bennett8Digitos)='SI',6,4),2);
                  except
                    rsp:='Error en Importe';
                  end;
                  if rsp='OK' then begin
                    ss:=ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,4,' ');
                    if ss[1]='P' then begin
                      delete(ss,1,1);
                      xp:=StrToIntDef(ss,0);
                      xcomb:=CombustibleEnPosicion(xpos,xp);
                    end
                    else begin
                      xcomb:=StrToIntDef(ss,0);
                      xp:=PosicionDeCombustible(xpos,xcomb);
                    end;
                    if xp>0 then begin
                      TPosCarga[SnPosCarga].finventa:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,5,' '),0);
                      if rsp='OK' then
                        EnviaPreset(rsp,xcomb);
                    end
                    else rsp:='Combustible no existe en esta posicion';
                  end;
                end;
                if (not SwAplicaCmnd)and(rsp<>'OK') then
                   SwAplicaCmnd:=true;
              end
              else rsp:='Posicion de Carga no Disponible';
              if SwAplicaCmnd then
                TPosCarga[SnPosCarga].SwOCC:=false;
            end
            else rsp:='Posicion de Carga no Existe';
          end
          // ORDENA CARGA DE COMBUSTIBLE EN LITROS
          else if ss='OCL' then begin     // OCL POSCARGA LITROS COMBUSTIBLE TIPOVENTA FINVENTA BOUCHER
            SnPosCarga:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            xpos:=SnPosCarga;
            if (xpos<=MaximoDePosiciones) then begin
              rsp:='OK';
              if PosRegistrada(SnPosCarga) then begin
                if (TPosCarga[SnPosCarga].estatus in [1,3])or(TPosCarga[SnPosCarga].SwOCC) then begin
                  // Valida que se haya aplicado el PRESET
                  if TabCmnd[claveCmnd].SwNuevo then begin
                    TPosCarga[SnPosCarga].SwOCC:=false;
                    TabCmnd[claveCmnd].SwNuevo:=false;
                  end;
                  Swerr:=false;
                  if (TPosCarga[SnPosCarga].SwOCC) then begin
                    if (TPosCarga[SnPosCarga].SwCmndB) then begin
                      if (TPosCarga[SnPosCarga].estatus in [1,3])and(TPosCarga[SnPosCarga].ContOCC>0) then begin
                        TPosCarga[SnPosCarga].SwOCC:=false;
                      end
                      else if (TPosCarga[SnPosCarga].estatus in [1,3])and(TPosCarga[SnPosCarga].ContOCC<=0) then begin
                        rsp:='Error al aplicar PRESET';
                        TPosCarga[SnPosCarga].SwOCC:=false;
                        TPosCarga[SnPosCarga].ContOCC:=0;
                        Swerr:=true;
                      end;
                    end
                    else SwAplicaCmnd:=false;
                  end;
                  if (TPosCarga[SnPosCarga].estatus in [1,3])and(not TPosCarga[SnPosCarga].SwOCC)and(not swerr) then begin
                    TPosCarga[SnPosCarga].SwOCC:=true;
                    TPosCarga[SnPosCarga].SwCmndB:=false;
                    TPosCarga[SnPosCarga].HoraOcc:=Now;
                    
                    if TPosCarga[SnPosCarga].ContOCC=0 then
                      TPosCarga[SnPosCarga].ContOCC:=BennetReintentosPreset
                    else begin
                      dec(TPosCarga[SnPosCarga].ContOCC);
                      esperamiliseg(500);
                    end;
                    SwAplicaCmnd:=false;
                    try
                      SnLitros:=StrToFLoat(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,3,' '));
                      SnImporte:=0;
                      rsp:=ValidaCifra(SnLitros,4,0);
                      if rsp='OK' then
                        if (SnLitros<1) then
                          rsp:='Valor en cero no permitido'
                    except
                      rsp:='Error en Valor Litros';
                    end;
                    if rsp='OK' then begin
                      ss:=ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,4,' ');
                      if ss[1]='P' then begin
                        delete(ss,1,1);
                        xp:=StrToIntDef(ss,0);
                        xcomb:=CombustibleEnPosicion(xpos,xp);
                      end
                      else begin
                        xcomb:=StrToIntDef(ss,0);
                        xp:=PosicionDeCombustible(xpos,xcomb);
                      end;
                      if xp>0 then begin
                        TPosCarga[SnPosCarga].finventa:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,5,' '),0);
                        if rsp='OK' then begin
                          ss:='F'+IntToClaveNum(xpos,2)+FiltraStrNum(FormatFloat('0000',SnLitros));
                          ComandoConsolaBuff(ss,false);
                          EsperaMiliSeg(300);
                          TPosCarga[SnPosCarga].SwCmndF:=true;
                          if Bennett8Digitos<>'Si' then
                            SnImporte:=9999.99
                          else
                            SnImporte:=999999.99;

                          SnLitros:=0;
                          EnviaPreset(rsp,xcomb);
                        end;
                      end
                      else rsp:='Combustible no existe en esta posicion';
                    end;
                  end;
                  if (not SwAplicaCmnd)and(rsp<>'OK') then
                     SwAplicaCmnd:=true;
                end
                else rsp:='Posicion de Carga no Disponible';
                if SwAplicaCmnd then
                  TPosCarga[SnPosCarga].SwOCC:=false;
              end
              else rsp:='Posicion de Carga no Existe';
            end
            else rsp:='Posicion no Existe';
          end
          // ORDENA FIN DE VENTA
          else if ss='FINV' then begin
            xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            if (xpos<=MaximoDePosiciones) then begin
              rsp:='OK';
              if PosRegistrada(xpos) then begin
                TPosCarga[xpos].tipopago:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,3,' '),0);
                if TPosCarga[xpos].Estatus in [7,8,1] then begin // EOT
                  if (not TPosCarga[xpos].swcargando) then begin
                    ss:='J'+IntToClaveNum(xpos,2); // Fin de Venta
                    ComandoConsolaBuff(ss,False);
                  end
                  else
                    rsp:='Posicion no esta despachando';
                end
                else begin // EOT
                  rsp:='Posicion aun no esta en fin de venta';
                end;
              end
              else rsp:='Posicion de Carga no Existe';
            end
            else rsp:='Posicion no Existe';
          end
          // ORDENA ESPERA FIN DE VENTA
          else if ss='EFV' then begin
            xpos:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            rsp:='OK';
            if PosRegistrada(xpos) then
              if (TPosCarga[xpos].Estatus=5) then
                TPosCarga[xpos].finventa:=1
              else rsp:='Posicion debe estar Despachando'
            else rsp:='Posicion de Carga no Existe';
          end
          // CMND: DESAUTORIZA VENTA DE COMBUSTIBLE
          else if (ss='DVC')or(ss='PARAR') then begin
            rsp:='OK';
            xpos:=strtointdef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            if PosRegistrada(xpos) then begin
              if TPosCarga[xpos].ModoOpera='Normal' then begin
                if Bennett8Digitos<>'Si' then
                  ComandoConsolaBuff('P'+IntToClaveNum(xpos,2)+FiltraStrNum(FormatFloat('0000.00',9999.00)),false)
                else
                  ComandoConsolaBuff('5'+IntToClaveNum(xpos,2)+FiltraStrNum(FormatFloat('000000.00',999999.00)),false);
              end;
              ComandoConsolaBuff('E'+IntToClaveNum(xpos,2),false);
              if TPosCarga[xpos].estatus=2 then
                TPosCarga[xpos].tipopago:=0;
              TPosCarga[xpos].PresetImpo:=0;
              TPosCarga[xpos].PresetImpoN:=0;
            end
            else rsp:='Posicion no Existe';
          end
          else if (ss='REANUDAR') then begin
            rsp:='OK';
            xpos:=strtointdef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            if PosRegistrada(xpos) then begin
              if (TPosCarga[xpos].estatus in [6]) then begin
                ComandoConsolaBuff('S'+IntToClaveNum(xpos,2),False);
              end;
            end;
          end
          else if (ss='TOTAL') then begin
            SnPosCarga:=StrToIntDef(ExtraeElemStrSep(TabCmnd[claveCmnd].Comando,2,' '),0);
            xpos:=SnPosCarga;
            rsp:='OK';
            if not PosRegistrada(xpos) then begin
              rsp:='Posicion de Carga no Existe';
              SwAplicaCmnd:=True;
            end
            else with TPosCarga[xpos] do begin
              if estatus in [1,7] then begin
                // En fin de venta se leen los totales ya con la venta incluida
                if (not SwTotalesLeidos) or ((estatus=7) and (HoraTotales<HoraFinv)) then begin
                  SwCargaTotales:=True;
                  TabCmnd[claveCmnd].SwNuevo:=false;
                  SwAplicaCmnd:=False;
                  ComandoConsolaBuff('N'+IntToClaveNum(xpos,2),false);
                end;
                if not SwCargaTotales then begin
                  rsp:='OK'+FormatFloat('0.000',ToTalLitros[1])+'|'+FormatoMoneda(ToTalLitros[1]*LPrecios[TComb[1]])+'|'+
                                  FormatFloat('0.000',ToTalLitros[2])+'|'+FormatoMoneda(ToTalLitros[2]*LPrecios[TComb[2]])+'|'+
                                  FormatFloat('0.000',ToTalLitros[3])+'|'+FormatoMoneda(ToTalLitros[3]*LPrecios[TComb[3]]);
                  SwAplicaCmnd:=True;
                end
              end
              else if (estatus=9) and (SecondsBetween(Now,HoraFinv)<=5) and (SecondsBetween(Now,HoraTotales)>30) then begin
                TotalLitros[MangActual]:=TotalLitros[MangActual]+volumen;
                HoraTotales:=Now;
                rsp:='OK'+FormatFloat('0.000',ToTalLitros[1])+'|'+FormatoMoneda(ToTalLitros[1]*LPrecios[TComb[1]])+'|'+
                                FormatFloat('0.000',ToTalLitros[2])+'|'+FormatoMoneda(ToTalLitros[2]*LPrecios[TComb[2]])+'|'+
                                FormatFloat('0.000',ToTalLitros[3])+'|'+FormatoMoneda(ToTalLitros[3]*LPrecios[TComb[3]]);
                SwAplicaCmnd:=True;
              end
              else
                SwAplicaCmnd:=False;            
            end;
          end
          else rsp:='Comando no Soportado o no Existe';

          if SwAplicaCmnd then begin
            TabCmnd[claveCmnd].SwNuevo:=false;
            TabCmnd[claveCmnd].SwResp:=true;
            TabCmnd[claveCmnd].Respuesta:=rsp;
            AgregaLog('C '+LlenaStr(TabCmnd[claveCmnd].Comando,'I',40,' ')+' Respuesta: '+TabCmnd[claveCmnd].Respuesta);
          end;
        end;
      end;

      if not SwEsperaRsp then
        NumPaso:=1;
    end;
  finally
    try
      if (conectado) then
        Responder(TlkJSON.GenerateText(rootJSON));
    except
      on e:Exception do begin
        AgregaLog('Excepcion Timer1Timer Socket: '+e.Message);
        Timer1.Enabled:=False;
        Timer2.Enabled:=True;
      end;
    end;
  end;
end;

procedure Togcvdispensarios_bennett.EnviaPreset(var rsp:string;xcomb:integer);
var xpos,xp,xc:integer;
    ss:string;
begin
  rsp:='OK';
  xpos:=SnPosCarga;
  if not (TPosCarga[xpos].estatus in [1..3]) then begin
    rsp:='Posicion no Disponible';
    exit;
  end;
  if TPosCarga[xpos].SwDesHabilitado then begin
    AgregaLog('Preset no enviado Pos: '+IntToStr(xpos)+' - SwDesHabilitado='+BoolToStr(TPosCarga[xpos].SwDesHabilitado,True));
    rsp:='Posicion Bloqueada';
    exit;
  end;
  if SnImporte<>0 then begin
    ss:='K'+IntToClaveNum(xpos,2)+'2'; // Modo PrePago
    ComandoConsolaBuff(ss,false);
    if Bennett8Digitos<>'Si' then
      ss:='P'+IntToClaveNum(xpos,2)+FiltraStrNum(FormatFloat('0000.00',SnImporte))
    else
      ss:='5'+IntToClaveNum(xpos,2)+FiltraStrNum(FormatFloat('000000.00',SnImporte));
    ComandoConsolaBuff(ss,false);
    ss:='L'+IntToClaveNum(xpos,2)+NivelPrecioContado; // Nivel de Precios
    ComandoConsolaBuff(ss,false);
  end;

  ss:='S'+IntToClaveNum(xpos,2); // Autorizar

  if (SoportaSeleccionProducto='Si') and (xcomb>0) and (SnImporte<>9999) then with TPosCarga[xpos] do begin
    xp:=0;
    for xc:=1 to NoComb do
      if TComb[xc]=xcomb then
        xp:=TPos[xc];
    case xp of
      1:ss:=ss+char(33);   // 21h
      2:ss:=ss+char(34);   // 22h
      3:ss:=ss+char(40);   // 28h
      4:ss:=ss+char(36);   // 24h
    end;
  end;
  ComandoConsolaBuff(ss,false);
  TPosCarga[xpos].ContPreset:=5;
  TPosCarga[xpos].PresetComb:=xcomb;
  TPosCarga[xpos].PresetImpo:=SnImporte;
end;

function Togcvdispensarios_bennett.CombustibleEnPosicion(xpos,xposcarga:integer):integer;
var i:integer;
begin
  with TPosCarga[xpos] do begin
    result:=TComb[1];
    for i:=1 to NoComb do begin
      if TPos[i]=xposcarga then
        result:=TComb[i];
    end;
  end;
end;

function Togcvdispensarios_bennett.MangueraEnPosicion(xpos,xposcarga:integer):integer;
var i:integer;
begin
  with TPosCarga[xpos] do begin
    result:=TMang[1];
    for i:=1 to NoComb do begin
      if TPos[i]=xposcarga then
        result:=TMang[i];
    end;
    if Result=4 then
      Result:=3;
  end;
end;

function Togcvdispensarios_bennett.EjecutaComando(xCmnd:string):integer;
var ind:integer;
begin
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
    SwNuevo:=True;
    Respuesta:='';
  end;
  Result:=FolioCmnd;
end;

function Togcvdispensarios_bennett.ResultadoComando(xFolio:integer):string;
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

function Togcvdispensarios_bennett.ValidaCifra(xvalor:real;xenteros,xdecimales:byte):string;
var xmax,xaux:real;
    i:integer;
begin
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
end;

function Togcvdispensarios_bennett.PosicionDeCombustible(xpos,xcomb:integer):integer;
var i:integer;
begin
  with TPosCarga[xpos] do begin
    result:=0;
    if xcomb>0 then begin
      for i:=1 to NoComb do begin
        if TComb[i]=xcomb then
          result:=TComb[i];
      end;
    end
    else result:=1;
  end;
end;

function Togcvdispensarios_bennett.PosRegistrada(xpos:integer):boolean;
begin
  Result:=(xpos>=1)and(xpos<=MaxPosCarga)and(xpos<=MaximoDePosiciones)
          and TPosCarga[xpos].SwRegistrada;
end;

procedure Togcvdispensarios_bennett.Iniciar(folio:Integer);
var
    haspObj   : OleVariant;
    haspPath  : string;
    haspResult: string;
    haspMessage:string;
begin
  try
    CoInitialize(nil);
    try
//      if GSentinelKey <> '' then begin
//        try
//          haspPath    := ExtractFilePath(ParamStr(0));
//          haspObj     := CreateOleObject('HaspDelphiAdapter.HaspAdapter');
//          haspResult  := haspObj.CheckKey(haspPath, GSentinelKey);
//          haspMessage := ExtraeElemStrSep(haspResult,2,'|');
//          haspResult  := ExtraeElemStrSep(haspResult,1,'|');
//
//          AgregaLog('HASP CheckKey resultado: '+haspResult);
//          if haspResult <> 'True' then begin
//            AgregaLog('HASP: llave invalida, servicio no iniciado - ' + haspMessage);
//            AddPeticionJSON(folio, 'False|Llave de seguridad HASP no valida:' + haspMessage + '|');
//            GuardarLog(0);
//            Exit;
//          end;
//        except
//          on e:Exception do begin
//            AgregaLog('HASP: error al verificar llave: '+e.Message);
//            GuardarLog(0);
//            AddPeticionJSON(folio, 'False|Error al verificar llave HASP: '+e.Message+'|');
//            Exit;
//          end;
//        end;
//      end
//      else begin
//        AgregaLog('HASP: SentinelKey no configurado en .ini, se omite validacion');
//        AddPeticionJSON(folio, 'False|SentinelKey no configurado en .ini');
//        Exit;
//      end;

      if (not pSerial.Open) then begin
        if (estado=-1) then begin
          AddPeticionJSON(folio, 'False|No se han recibido los parametros de inicializacion|');
          Exit;
        end
        else if detenido then
          pSerial.Open:=True;
      end;

      detenido:=False;
      estado:=1;
      Timer1.Enabled:=True;
      Timer2.Enabled:=False;
      numPaso:=0;
      SetEstadoJSON(estado);
      AddPeticionJSON(folio, 'True|');
      Responder(TlkJSON.GenerateText(rootJSON));
    except
      on e:Exception do
        AddPeticionJSON(folio, 'False|'+e.Message+'|');
    end;
  finally
    CoUninitialize;
  end;
end;

procedure Togcvdispensarios_bennett.Detener(folio:Integer);
begin
  try
    if estado=-1 then begin
      AddPeticionJSON(folio, 'False|El proceso no se ha iniciado aun|');
      Exit;
    end;

    if not detenido then begin
      pSerial.Open:=False;
      Timer1.Enabled:=False;
      Timer2.Enabled:=True;
      detenido:=True;
      estado:=0;
      SetEstadoJSON(estado);
      AddPeticionJSON(folio, 'True|');
    end
    else
      AddPeticionJSON(folio, 'False|El proceso ya habia sido detenido|')
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|'+e.Message+'|');
  end;
end;

function Togcvdispensarios_bennett.ObtenerEstado: string;
begin
  Result:='True|'+IntToStr(estado)+'|';
end;

procedure Togcvdispensarios_bennett.GuardarLog(folio:Integer);
begin
  try
    AgregaLog(InfoVersionModulo('UIGASBENNETT'));
    ListaLog.SaveToFile(rutaLog+'\LogDisp'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
    GuardarLogPetRes(0);
    GuardaLogComandos;
    if folio>0 then
      AddPeticionJSON(folio, 'True|'+rutaLog+'\LogDisp'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
  except
    on e:Exception do
      if folio>0 then AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.GuardarLogPetRes(folio:Integer);
begin
  try
    AgregaLogPetRes(InfoVersionModulo('UIGASBENNETT'));
    ListaLogPetRes.SaveToFile(rutaLog+'\LogDispPetRes'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
    if folio>0 then
      AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      if folio>0 then AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.ObtenerLog(folio:Integer; r: Integer);
var
  i:Integer;
  res:string;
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

  res:='True|';

  for i:=i to ListaLog.Count-1 do
    res:=res+ListaLog[i]+'|';
    
  AddPeticionJSON(folio, res);
end;

procedure Togcvdispensarios_bennett.ObtenerLogPetRes(folio:Integer; r: Integer);
var
  i:Integer;
  res:string;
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

  res:='True|';

  for i:=i to ListaLogPetRes.Count-1 do
    res:=res+ListaLogPetRes[i]+'|';
    
  AddPeticionJSON(folio, res);
end;

procedure Togcvdispensarios_bennett.AutorizarVenta(folio:Integer; msj: string);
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
      AddPeticionJSON(folio, 'False|Favor de indicar la cantidad que se va a despachar|');
      Exit;
    end;

    posCarga:=ExtraeElemStrSep(msj,1,'|');

    if posCarga='' then begin
      AddPeticionJSON(folio, 'False|Favor de indicar la posicion de carga|');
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

    AddPeticionJSON(folio, 'True|'+IntToStr(EjecutaComando(cmd+' '+posCarga+' '+cantidad+' '+comb+' '+finv))+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.Timer1Timer(Sender: TObject);
begin
  try
    if SecondsBetween(Now,horaAct)>=2 then begin
      conectado:=False;
      socketResponse:=nil;
      try
        ClientSocket1.Active:=False;
      except
      end;
      Timer1.Enabled:=False;
      Timer2.Enabled:=True;
      Exit;
    end;

    if not SwEsperaRsp then begin // NO HAY COMANDOS EN PROCESO
      ComandoConsola('B00');
    end
    else begin // HAY COMANDOS EN PROCESO
      inc(ContEsperaRsp);
      if ContEsperaRsp>MaxEsperaRsp then begin
        ContEsperaRsp:=0;
        case CharCmnd of
         'B':LineaTimer:=idStx+idStx+'B00'+idEtx+'.*';
         'A','N':LineaTimer:=idStx+CharCmnd+'00'+idEtx+'.*';
         else LineaTimer:=idNak;
        end;
        ProcesaLinea;
      end;
    end;
  except
  end;
end;

procedure Togcvdispensarios_bennett.RespuestaComando(folio:Integer; msj: string);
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
        resp:=copy(resp,3,Length(resp)-2)+'|'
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

procedure Togcvdispensarios_bennett.DetenerVenta(folio:Integer; msj: string);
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

procedure Togcvdispensarios_bennett.ReanudarVenta(folio:Integer; msj: string);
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

procedure Togcvdispensarios_bennett.ActivaModoPrepago(folio:Integer; msj: string);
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
      for xpos:=1 to MaxPosCarga do
        TPosCarga[xpos].ModoOpera:='Prepago';
    end
    else if PosRegistrada(xpos) then
      TPosCarga[xpos].ModoOpera:='Prepago';

    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.DesactivaModoPrepago(folio:Integer; msj: string);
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
      for xpos:=1 to MaxPosCarga do
        TPosCarga[xpos].ModoOpera:='Prepago';
    end
    else if PosRegistrada(xpos) then
      TPosCarga[xpos].ModoOpera:='Prepago';

    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;                                                     

procedure Togcvdispensarios_bennett.FinVenta(folio:Integer; msj: string);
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

function Togcvdispensarios_bennett.TransaccionPosCarga(msj: string): string;
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos<0 then begin
      Result:='False|Favor de indicar correctamente la posicion de carga|';
      Exit;
    end;

    if not PosRegistrada(xpos) then begin
      Result:='False|La posicion de carga no se encuentra registrada|';
      Exit;
    end;

    with TPosCarga[xpos] do
      Result:='True|'+FormatDateTime('yyyy-mm-dd',HoraFinv)+'T'+FormatDateTime('hh:nn',HoraFinv)+'|'+IntToStr(MangActual)+'|'+IntToStr(CombActual)+'|'+
              FormatFloat('0.000',volumen)+'|'+FormatFloat('0.00',precio)+'|'+FormatFloat('0.00',importe)+'|';
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

function Togcvdispensarios_bennett.EstadoPosiciones(msj: string): string;
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);
    if xpos<0 then begin
      Result:='False|Favor de indicar correctamente la posicion de carga|';
      Exit;
    end;

    if LinEstadoGen='' then begin
      Result:='False|Error de comunicacion|';
      Exit;
    end;

    if xpos>0 then begin
      if (not PosRegistrada(xpos))or(xpos>Length(LinEstadoGen)) then
        Result:='False|La posicion de carga no se encuentra registrada|'
      else
        Result:='True|'+LinEstadoGen[xpos]+'|';
    end
    else
      Result:='True|'+LinEstadoGen+'|';
  except
    on e:Exception do
      Result:='False|Excepcion: '+e.Message+'|';
  end;
end;

procedure Togcvdispensarios_bennett.TotalesBomba(folio:Integer; msj: string);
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
    if (xfolioCmnd>0) and PosRegistrada(xpos) and (TPosCarga[xpos].SwTotalesLeidos) and (TPosCarga[xpos].estatus in [1,7]) then begin
      for i:=1 to 200 do if (TabCmnd[i].SwActivo) and (TabCmnd[i].folio=xfolioCmnd) then begin
        with TPosCarga[xpos] do
          TabCmnd[i].Respuesta:='OK'+FormatFloat('0.000',ToTalLitros[1])+'|'+FormatoMoneda(ToTalLitros[1]*LPrecios[TComb[1]])+'|'+
                                     FormatFloat('0.000',ToTalLitros[2])+'|'+FormatoMoneda(ToTalLitros[2]*LPrecios[TComb[2]])+'|'+
                                     FormatFloat('0.000',ToTalLitros[3])+'|'+FormatoMoneda(ToTalLitros[3]*LPrecios[TComb[3]]);
        TabCmnd[i].SwNuevo:=false;
        TabCmnd[i].SwResp:=true;
        AgregaLog('C '+LlenaStr(TabCmnd[i].Comando,'I',40,' ')+' Respuesta: '+TabCmnd[i].Respuesta);
        Break;
      end;
    end;

    valor:=IfThen(xfolioCmnd>0, 'True', 'False');

    AddPeticionJSON(folio, valor+'|0|0|0|0|0|0|'+IntToStr(xfolioCmnd)+'|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.Shutdown(folio:Integer);
begin
  if estado>0 then
    AddPeticionJSON(folio, 'False|El servicio esta en proceso, no fue posible detenerlo|')
  else begin
    ServiceThread.Terminate;
    AddPeticionJSON(folio, 'True|');
  end;
end;

procedure Togcvdispensarios_bennett.Bloquear(folio:Integer; msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);

    if xpos<0 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if (xpos<=MaximoDePosiciones) then begin
      if xpos=0 then begin
        if not ContieneChar(LinEstadoGen,'2') then begin
          for xpos:=1 to MaxPosCarga do
            TPosCarga[xpos].SwDesHabilitado:=True;
          AddPeticionJSON(folio, 'True|');
        end
        else
          AddPeticionJSON(folio, 'False|Existen posiciones cargando combustible|');
      end
      else if PosRegistrada(xpos) then begin
        if not TPosCarga[xpos].swcargando then begin
          TPosCarga[xpos].SwDesHabilitado:=True;
          AddPeticionJSON(folio, 'True|');
        end
        else
          AddPeticionJSON(folio, 'False|Posicion esta cargando combustible|');
      end
      else
        AddPeticionJSON(folio, 'False|Posicion de Carga no Existe|');
    end
    else AddPeticionJSON(folio, 'False|Posicion no Existe|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.Desbloquear(folio:Integer; msj: string);
var
  xpos:Integer;
begin
  try
    xpos:=StrToIntDef(msj,-1);

    if xpos<0 then begin
      AddPeticionJSON(folio, 'False|Favor de indicar correctamente la posicion de carga|');
      Exit;
    end;

    if (xpos<=MaximoDePosiciones) then begin
      if xpos=0 then begin
        for xpos:=1 to MaxPosCarga do
          TPosCarga[xpos].SwDesHabilitado:=False;
        AddPeticionJSON(folio, 'True|');
      end
      else if PosRegistrada(xpos) then begin
        TPosCarga[xpos].SwDesHabilitado:=False;
        AddPeticionJSON(folio, 'True|');
      end
      else
        AddPeticionJSON(folio, 'False|Posicion de Carga no Existe|');
    end
    else AddPeticionJSON(folio, 'False|Posicion no Existe|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.Inicializar(folio:Integer; msj: string);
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

    SoportaSeleccionProducto:='Si';
    Bennett8Digitos:='No';
    BennetReintentosPreset:=5;
    for i:=1 to NoElemStrEnter(variables) do begin
      variable:=ExtraeElemStrEnter(variables,i);
      if UpperCase(ExtraeElemStrSep(variable,1,'='))='SOPORTASELECCIONPRODUCTO' then
        SoportaSeleccionProducto:=ExtraeElemStrSep(variable,2,'=')
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='BENNETT8DIGITOS' then
        Bennett8Digitos:=ExtraeElemStrSep(variable,2,'=')
      else if UpperCase(ExtraeElemStrSep(variable,1,'='))='BENNETREINTENTOSPRESET' then
        BennetReintentosPreset:=StrToIntDef(ExtraeElemStrSep(variable,2,'='),5);
    end;

    consolas := js.Field['Consoles'];

    datosPuerto:=VarToStr(consolas.Child[0].Field['Connection'].Value);

    resultado:=IniciaPSerial(datosPuerto);

    if resultado<>'' then begin
      AddPeticionJSON(folio, resultado);
      Exit;
    end;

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
        AddPeticionJSON(folio, 'False|El precio '+IntToStr(productID)+' es incorrecto|');
        Exit;
      end;
      LPrecios[productID]:=productos.Child[i].Field['Price'].Value;    
    end;
    PreciosInicio:=False;
    estado:=0;
    SwBcc:=false;
    
    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
  end;
end;

procedure Togcvdispensarios_bennett.LiberaInicializacion;
var
  i:Integer;
begin
  // Detiene el sondeo, cierra el puerto y deja el servicio como no inicializado
  Timer1.Enabled:=False;
  if pSerial.Open then
    pSerial.Open:=False;
  for i:=1 to 200 do begin
    TabCmnd[i].SwActivo:=False;
    TabCmnd[i].SwResp:=False;
    TabCmnd[i].SwNuevo:=False;
  end;
  // Cola y estado de la comunicacion con la consola
  ListaCmnd.Clear;
  SwEsperaRsp:=False;
  ContEsperaRsp:=0;
  ContadorAlarma:=0;
  LineaBuff:='';
  Linea:='';
  LineaTimer:='';
  SwBcc:=False;
  FinLinea:=False;
  NumPaso:=0;
  MaxPosCargaActiva:=0;
  for i:=1 to 4 do
    LPrecios[i]:=0;
  detenido:=True;
  estado:=-1;
  SetEstadoJSON(estado);
  Timer2.Enabled:=True;
end;

procedure Togcvdispensarios_bennett.Terminar(folio:Integer);
begin
  if estado>0 then
    AddPeticionJSON(folio, 'False|El servicio no esta detenido, no es posible terminar la comunicacion|')
  else begin
    Timer1.Enabled:=False;
    Timer2.Enabled:=False;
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

function Togcvdispensarios_bennett.CRC16(Data: AnsiString): AnsiString;
var
  aCrc:TCRC;
  pin : Pointer;
  insize:Cardinal;
begin
  insize:=Length(Data);
  pin:=@Data[1];
  aCrc:=TCRC.Create(CRC16Desc);
  aCrc.CalcBlock(pin,insize);
  Result:=UpperCase(IntToHex(aCrc.Finish,4));
  aCrc.Destroy;
end;

procedure Togcvdispensarios_bennett.Login(folio:Integer; mensaje: string);
var
  usuario,password:string;
begin
  usuario:=ExtraeElemStrSep(mensaje,1,'|');
  password:=ExtraeElemStrSep(mensaje,2,'|');
  if MD5(usuario+'|'+FormatDateTime('yyyy-mm-dd',Date)+'T'+FormatDateTime('hh:nn',Now))<>password then
    AddPeticionJSON(folio, 'False|Password invalido|')
  else begin
    Token:=MD5(usuario+'|'+FormatDateTime('yyyy-mm-dd',Date)+'T'+FormatDateTime('hh:nn',Now));
    AddPeticionJSON(folio, 'True|'+Token+'|');
  end;
end;

function Togcvdispensarios_bennett.MD5(const usuario: string): string;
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

procedure Togcvdispensarios_bennett.Parametros(folio:Integer; json: string);
var 
  js: TlkJSONBase;
begin
  try
    js := TlkJSON.ParseText(json);
    if js.Field['CounterToPaySale'].Value>0 then
      SegundosFinv := js.Field['CounterToPaySale'].Value;
    AddPeticionJSON(folio, 'True|');
  except
    on e:Exception do begin
      SegundosFinv:=30;
      AddPeticionJSON(folio, 'False|Excepcion: '+e.Message+'|');
    end;
  end;
end;

procedure Togcvdispensarios_bennett.Logout(folio:Integer);
begin
  Token:='';
  AddPeticionJSON(folio, 'True|');
end;

procedure Togcvdispensarios_bennett.IniciarPrecios;
var
  xpos,i:Integer;
  ss:String;
begin
  for xpos:=1 to MaxPosCargaActiva do begin
    with TPosCarga[xpos] do if SwRegistrada then begin
      for i:=1 to NoComb do begin
        if not (TComb[i] in [1..4]) then
          Continue;
        if LPrecios[TComb[i]]<=0 then
          Continue;
        // precio contado
        ss:='U'+IntToClaveNum(xpos,2)+NivelPrecioContado+IntToStr(TPos[i])+FiltraStrNum(FormatoNumeroSinComas(LPrecios[TComb[i]],5,2));
        ComandoConsolaBuff(ss,false);
        esperamiliseg(100);
        // precio credito
        ss:='U'+IntToClaveNum(xpos,2)+NivelPrecioCredito+IntToStr(TPos[i])+FiltraStrNum(FormatoNumeroSinComas(LPrecios[TComb[i]],5,2));
        ComandoConsolaBuff(ss,false);
        esperamiliseg(100);
      end;
    end;
  end;
  PreciosInicio:=False;
end;

procedure Togcvdispensarios_bennett.GuardaLogComandos;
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
    ListaComandos.SaveToFile(rutaLog+'\LogDispComandos'+FiltraStrNum(FechaHoraToStr(Now))+'.txt');
  except
    on e:Exception do
      Exception.Create('GuardaLogComandos: '+e.Message);
  end;

end;

function Togcvdispensarios_bennett.Decrypt(data, key3DES: string): string;
var
  key128 : TKey128;
  dataOut : string;
begin
  GenerateMD5Key(key128, Key3DES);
  TripleDESEncryptString(data,dataOut,key128,false);
  dataOut := UTF8Decode(dataOut);
  Result := dataOut;
end;

function Togcvdispensarios_bennett.Encrypt(data, key3DES: string): string;
var
  key128 : TKey128;
  dataIn,dataOut : string;
begin
  dataIn := UTF8Encode(data);
  GenerateMD5Key(key128, Key3DES);
  TripleDESEncryptString(dataIn,dataOut,key128,true);
  Result := dataOut;
end;

function Togcvdispensarios_bennett.ExtraeElemStrEnter(xstr: string;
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

function Togcvdispensarios_bennett.NoElemStrEnter(xstr: string): word;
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

end.
