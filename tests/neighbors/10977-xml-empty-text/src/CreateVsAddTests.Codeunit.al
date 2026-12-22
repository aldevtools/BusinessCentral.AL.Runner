codeunit 50802 "NXE CreateVsAdd Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NXE Helpers";
        Cells: Codeunit "NXE CreateVsAdd Cells";

    [Test]
    procedure Create_S_E1N()
    begin
        H.Check(Cells.S_E1N__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.S_E1N_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.S_E1N_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 m="1" />x</n>');
        H.Check(Cells.S_E1N_El(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e3 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.S_E1N_Tx(false), 'ok|2/ET/No/<n>\r\n  <e1 />t3</n>|T3=t3|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>');
    end;

    [Test]
    procedure Create_S_E1A()
    begin
        H.Check(Cells.S_E1A__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.S_E1A_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.S_E1A_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.S_E1A_El(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e3 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e3 m="1" />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.S_E1A_Tx(false), 'ok|2/ET/No/<n>\r\n  <e1 />t3</n>|T3=t3|mut=2/ET/No/<n>\r\n  <e1 />MUT</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
    end;

    [Test]
    procedure Create_S_E1R()
    begin
        H.Check(Cells.S_E1R__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_E1R_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_E1R_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 m="1" />x</n>|Q=<q />');
        H.Check(Cells.S_E1R_El(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e3 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e3 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_E1R_Tx(false), 'ok|2/ET/No/<n>\r\n  <e1 />t3</n>|T3=t3|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_E1D()
    begin
        H.Check(Cells.S_E1D__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.S_E1D_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.S_E1D_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.S_E1D_El(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e3 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e3 m="1" />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.S_E1D_Tx(false), 'ok|2/ET/No/<n>\r\n  <e1 />t3</n>|T3=t3|mut=2/ET/No/<n>\r\n  <e1 />MUT</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
    end;

    [Test]
    procedure Create_S_T1N()
    begin
        H.Check(Cells.S_T1N__(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.S_T1N_e(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.S_T1N_x(false), 'ok|1/T/No/<n>t1x</n>|T1=t1x|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.S_T1N_El(false), 'ok|2/TE/No/<n>t1<e3 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e3 m="1" /></n>');
        H.Check(Cells.S_T1N_Tx(false), 'ok|2/TT/No/<n>t1t3</n>|T1=t1|T3=t3|mut=2/TT/No/<n>MUTMUT</n>');
    end;

    [Test]
    procedure Create_S_T1A()
    begin
        H.Check(Cells.S_T1A__(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>t1</n>|Q=<q>MUT</q>');
        H.Check(Cells.S_T1A_e(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>t1</n>|Q=<q>MUT</q>');
        H.Check(Cells.S_T1A_x(false), 'ok|1/T/No/<n>t1x</n>|T1=t1|mut=1/T/No/<n>t1x</n>|Q=<q>MUT</q>');
        H.Check(Cells.S_T1A_El(false), 'ok|2/TE/No/<n>t1<e3 /></n>|T1=t1|mut=2/TE/No/<n>t1<e3 m="1" /></n>|Q=<q>MUT</q>');
        H.Check(Cells.S_T1A_Tx(false), 'ok|2/TT/No/<n>t1t3</n>|T1=t1|T3=t3|mut=2/TT/No/<n>t1MUT</n>|Q=<q>MUT</q>');
    end;

    [Test]
    procedure Create_S_T1R()
    begin
        H.Check(Cells.S_T1R__(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>MUT</n>|Q=<q />');
        H.Check(Cells.S_T1R_e(false), 'ok|1/T/No/<n>t1</n>|T1=t1|mut=1/T/No/<n>MUT</n>|Q=<q />');
        H.Check(Cells.S_T1R_x(false), 'ok|1/T/No/<n>t1x</n>|T1=t1x|mut=1/T/No/<n>MUT</n>|Q=<q />');
        H.Check(Cells.S_T1R_El(false), 'ok|2/TE/No/<n>t1<e3 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e3 m="1" /></n>|Q=<q />');
        H.Check(Cells.S_T1R_Tx(false), 'ok|2/TT/No/<n>t1t3</n>|T1=t1|T3=t3|mut=2/TT/No/<n>MUTMUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_M1N()
    begin
        H.Check(Cells.S_M1N__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--MUT-->\r\n</n>');
        H.Check(Cells.S_M1N_e(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--MUT-->\r\n</n>');
        H.Check(Cells.S_M1N_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--MUT-->x</n>');
        H.Check(Cells.S_M1N_El(false), 'ok|2/CE/No/<n>\r\n  <!--m1-->\r\n  <e3 />\r\n</n>|mut=2/CE/No/<n>\r\n  <!--MUT-->\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.S_M1N_Tx(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->t3</n>|T3=t3|mut=2/CT/No/<n>\r\n  <!--MUT-->MUT</n>');
    end;

    [Test]
    procedure Create_S_M1A()
    begin
        H.Check(Cells.S_M1A__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--m1-->\r\n</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.S_M1A_e(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--m1-->\r\n</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.S_M1A_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--m1-->x</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.S_M1A_El(false), 'ok|2/CE/No/<n>\r\n  <!--m1-->\r\n  <e3 />\r\n</n>|mut=2/CE/No/<n>\r\n  <!--m1-->\r\n  <e3 m="1" />\r\n</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.S_M1A_Tx(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->t3</n>|T3=t3|mut=2/CT/No/<n>\r\n  <!--m1-->MUT</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
    end;

    [Test]
    procedure Create_S_M1R()
    begin
        H.Check(Cells.S_M1R__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--MUT-->\r\n</n>|Q=<q />');
        H.Check(Cells.S_M1R_e(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--MUT-->\r\n</n>|Q=<q />');
        H.Check(Cells.S_M1R_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--MUT-->x</n>|Q=<q />');
        H.Check(Cells.S_M1R_El(false), 'ok|2/CE/No/<n>\r\n  <!--m1-->\r\n  <e3 />\r\n</n>|mut=2/CE/No/<n>\r\n  <!--MUT-->\r\n  <e3 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_M1R_Tx(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->t3</n>|T3=t3|mut=2/CT/No/<n>\r\n  <!--MUT-->MUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_D1N()
    begin
        H.Check(Cells.S_D1N__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[MUT]]></n>');
        H.Check(Cells.S_D1N_e(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[MUT]]></n>');
        H.Check(Cells.S_D1N_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[MUT]]>x</n>');
        H.Check(Cells.S_D1N_El(false), 'ok|2/DE/No/<n><![CDATA[d1]]><e3 /></n>|mut=2/DE/No/<n><![CDATA[MUT]]><e3 m="1" /></n>');
        H.Check(Cells.S_D1N_Tx(false), 'ok|2/DT/No/<n><![CDATA[d1]]>t3</n>|T3=t3|mut=2/DT/No/<n><![CDATA[MUT]]>MUT</n>');
    end;

    [Test]
    procedure Create_S_D1A()
    begin
        H.Check(Cells.S_D1A__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[d1]]></n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.S_D1A_e(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[d1]]></n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.S_D1A_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[d1]]>x</n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.S_D1A_El(false), 'ok|2/DE/No/<n><![CDATA[d1]]><e3 /></n>|mut=2/DE/No/<n><![CDATA[d1]]><e3 m="1" /></n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.S_D1A_Tx(false), 'ok|2/DT/No/<n><![CDATA[d1]]>t3</n>|T3=t3|mut=2/DT/No/<n><![CDATA[d1]]>MUT</n>|Q=<q><![CDATA[MUT]]></q>');
    end;

    [Test]
    procedure Create_S_D1R()
    begin
        H.Check(Cells.S_D1R__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[MUT]]></n>|Q=<q />');
        H.Check(Cells.S_D1R_e(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[MUT]]></n>|Q=<q />');
        H.Check(Cells.S_D1R_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[MUT]]>x</n>|Q=<q />');
        H.Check(Cells.S_D1R_El(false), 'ok|2/DE/No/<n><![CDATA[d1]]><e3 /></n>|mut=2/DE/No/<n><![CDATA[MUT]]><e3 m="1" /></n>|Q=<q />');
        H.Check(Cells.S_D1R_Tx(false), 'ok|2/DT/No/<n><![CDATA[d1]]>t3</n>|T3=t3|mut=2/DT/No/<n><![CDATA[MUT]]>MUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_I1N()
    begin
        H.Check(Cells.S_I1N__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 MUT?>\r\n</n>');
        H.Check(Cells.S_I1N_e(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 MUT?>\r\n</n>');
        H.Check(Cells.S_I1N_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 MUT?>x</n>');
        H.Check(Cells.S_I1N_El(false), 'ok|2/PE/No/<n>\r\n  <?i1 dd?>\r\n  <e3 />\r\n</n>|mut=2/PE/No/<n>\r\n  <?i1 MUT?>\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.S_I1N_Tx(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>t3</n>|T3=t3|mut=2/PT/No/<n>\r\n  <?i1 MUT?>MUT</n>');
    end;

    [Test]
    procedure Create_S_I1A()
    begin
        H.Check(Cells.S_I1A__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.S_I1A_e(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.S_I1A_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 dd?>x</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.S_I1A_El(false), 'ok|2/PE/No/<n>\r\n  <?i1 dd?>\r\n  <e3 />\r\n</n>|mut=2/PE/No/<n>\r\n  <?i1 dd?>\r\n  <e3 m="1" />\r\n</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.S_I1A_Tx(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>t3</n>|T3=t3|mut=2/PT/No/<n>\r\n  <?i1 dd?>MUT</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
    end;

    [Test]
    procedure Create_S_I1R()
    begin
        H.Check(Cells.S_I1R__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 MUT?>\r\n</n>|Q=<q />');
        H.Check(Cells.S_I1R_e(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 MUT?>\r\n</n>|Q=<q />');
        H.Check(Cells.S_I1R_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 MUT?>x</n>|Q=<q />');
        H.Check(Cells.S_I1R_El(false), 'ok|2/PE/No/<n>\r\n  <?i1 dd?>\r\n  <e3 />\r\n</n>|mut=2/PE/No/<n>\r\n  <?i1 MUT?>\r\n  <e3 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_I1R_Tx(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>t3</n>|T3=t3|mut=2/PT/No/<n>\r\n  <?i1 MUT?>MUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_A1N()
    begin
        H.Check(Cells.S_A1N__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="MUT" />');
        H.Check(Cells.S_A1N_e(false), 'ok|0//No/<n a1="v"></n>|mut=0//No/<n a1="MUT"></n>');
        H.Check(Cells.S_A1N_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="MUT">x</n>');
        H.Check(Cells.S_A1N_El(false), 'ok|1/E/No/<n a1="v">\r\n  <e3 />\r\n</n>|mut=1/E/No/<n a1="MUT">\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.S_A1N_Tx(false), 'ok|1/T/No/<n a1="v">t3</n>|T3=t3|mut=1/T/No/<n a1="MUT">MUT</n>');
    end;

    [Test]
    procedure Create_S_A1A()
    begin
        H.Check(Cells.S_A1A__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="v" />|Q=<q a1="MUT" />');
        H.Check(Cells.S_A1A_e(false), 'ok|0//No/<n a1="v"></n>|mut=0//No/<n a1="v"></n>|Q=<q a1="MUT" />');
        H.Check(Cells.S_A1A_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="v">x</n>|Q=<q a1="MUT" />');
        H.Check(Cells.S_A1A_El(false), 'ok|1/E/No/<n a1="v">\r\n  <e3 />\r\n</n>|mut=1/E/No/<n a1="v">\r\n  <e3 m="1" />\r\n</n>|Q=<q a1="MUT" />');
        H.Check(Cells.S_A1A_Tx(false), 'ok|1/T/No/<n a1="v">t3</n>|T3=t3|mut=1/T/No/<n a1="v">MUT</n>|Q=<q a1="MUT" />');
    end;

    [Test]
    procedure Create_S_A1R()
    begin
        H.Check(Cells.S_A1R__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="MUT" />|Q=<q />');
        H.Check(Cells.S_A1R_e(false), 'ok|0//No/<n a1="v"></n>|mut=0//No/<n a1="MUT"></n>|Q=<q />');
        H.Check(Cells.S_A1R_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="MUT">x</n>|Q=<q />');
        H.Check(Cells.S_A1R_El(false), 'ok|1/E/No/<n a1="v">\r\n  <e3 />\r\n</n>|mut=1/E/No/<n a1="MUT">\r\n  <e3 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.S_A1R_Tx(false), 'ok|1/T/No/<n a1="v">t3</n>|T3=t3|mut=1/T/No/<n a1="MUT">MUT</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_NEN()
    begin
        H.Check(Cells.S_NEN__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>');
        H.Check(Cells.S_NEN_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>');
        H.Check(Cells.S_NEN_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>');
    end;

    [Test]
    procedure Create_S_NEA()
    begin
        H.Check(Cells.S_NEA__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 />\r\n</q>');
        H.Check(Cells.S_NEA_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 />\r\n</q>');
        H.Check(Cells.S_NEA_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>|Q=<q>\r\n  <e1 />\r\n</q>');
    end;

    [Test]
    procedure Create_S_NER()
    begin
        H.Check(Cells.S_NER__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q />');
        H.Check(Cells.S_NER_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Q=<q />');
        H.Check(Cells.S_NER_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_NED()
    begin
        H.Check(Cells.S_NED__(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 />');
        H.Check(Cells.S_NED_e(false), 'ok|1/E/No/<n>\r\n  <e1 />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 />');
        H.Check(Cells.S_NED_x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|mut=2/ET/No/<n>\r\n  <e1 />x</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 />');
    end;

    [Test]
    procedure Create_S_NTN()
    begin
        H.Check(Cells.S_NTN__(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>');
        H.Check(Cells.S_NTN_e(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>');
        H.Check(Cells.S_NTN_x(false), 'ok|1/T/No/<n>t1x</n>|mut=1/T/No/<n>t1x</n>');
    end;

    [Test]
    procedure Create_S_NTA()
    begin
        H.Check(Cells.S_NTA__(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>|Q=<q>t1</q>');
        H.Check(Cells.S_NTA_e(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>|Q=<q>t1</q>');
        H.Check(Cells.S_NTA_x(false), 'ok|1/T/No/<n>t1x</n>|mut=1/T/No/<n>t1x</n>|Q=<q>t1</q>');
    end;

    [Test]
    procedure Create_S_NTR()
    begin
        H.Check(Cells.S_NTR__(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>|Q=<q />');
        H.Check(Cells.S_NTR_e(false), 'ok|1/T/No/<n>t1</n>|mut=1/T/No/<n>t1</n>|Q=<q />');
        H.Check(Cells.S_NTR_x(false), 'ok|1/T/No/<n>t1x</n>|mut=1/T/No/<n>t1x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_S_L0N()
    begin
        H.Check(Cells.S_L0N__(false), 'ok|0//Yes/<n />|LW=|mut=0//Yes/<n />');
        H.Check(Cells.S_L0N_e(false), 'ok|0//No/<n></n>|LW=|mut=0//No/<n></n>');
        H.Check(Cells.S_L0N_x(false), 'ok|1/T/No/<n>x</n>|LW=|mut=1/T/No/<n>x</n>');
        H.Check(Cells.S_L0N_El(false), 'ok|1/E/No/<n>\r\n  <e3 />\r\n</n>|LW=|mut=1/E/No/<n>\r\n  <e3 m="1" />\r\n</n>');
    end;

    [Test]
    procedure Create_S_L0A()
    begin
        H.Check(Cells.S_L0A__(false), 'ok|0//Yes/<n />|LW=|mut=0//Yes/<n />|Q=<q>\r\n  <e2 />\r\n</q>');
        H.Check(Cells.S_L0A_e(false), 'ok|0//No/<n></n>|LW=|mut=0//No/<n></n>|Q=<q>\r\n  <e2 />\r\n</q>');
        H.Check(Cells.S_L0A_x(false), 'ok|1/T/No/<n>x</n>|LW=|mut=1/T/No/<n>x</n>|Q=<q>\r\n  <e2 />\r\n</q>');
        H.Check(Cells.S_L0A_El(false), 'ok|1/E/No/<n>\r\n  <e3 />\r\n</n>|LW=|mut=1/E/No/<n>\r\n  <e3 m="1" />\r\n</n>|Q=<q>\r\n  <e2 />\r\n</q>');
    end;

    [Test]
    procedure Create_S_L2N()
    begin
        H.Check(Cells.S_L2N__(false), 'ok|1/T/No/<n>c&lt;ce /&gt;</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;</n>');
        H.Check(Cells.S_L2N_e(false), 'ok|1/T/No/<n>c&lt;ce /&gt;</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;</n>');
        H.Check(Cells.S_L2N_x(false), 'ok|1/T/No/<n>c&lt;ce /&gt;x</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;x</n>');
        H.Check(Cells.S_L2N_El(false), 'ok|2/TE/No/<n>c&lt;ce /&gt;<e3 /></n>|LW=[c][<ce />]|mut=2/TE/No/<n>c&lt;ce /&gt;<e3 m="1" /></n>');
    end;

    [Test]
    procedure Create_S_L2A()
    begin
        H.Check(Cells.S_L2A__(false), 'ok|1/T/No/<n>c&lt;ce /&gt;</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;</n>|Q=<q>\r\n  <e2>c<ce /></e2>\r\n</q>');
        H.Check(Cells.S_L2A_e(false), 'ok|1/T/No/<n>c&lt;ce /&gt;</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;</n>|Q=<q>\r\n  <e2>c<ce /></e2>\r\n</q>');
        H.Check(Cells.S_L2A_x(false), 'ok|1/T/No/<n>c&lt;ce /&gt;x</n>|LW=[c][<ce />]|mut=1/T/No/<n>c&lt;ce /&gt;x</n>|Q=<q>\r\n  <e2>c<ce /></e2>\r\n</q>');
        H.Check(Cells.S_L2A_El(false), 'ok|2/TE/No/<n>c&lt;ce /&gt;<e3 /></n>|LW=[c][<ce />]|mut=2/TE/No/<n>c&lt;ce /&gt;<e3 m="1" /></n>|Q=<q>\r\n  <e2>c<ce /></e2>\r\n</q>');
    end;

    [Test]
    procedure Create_B_E1N_1()
    begin
        H.Check(Cells.B_E1N_E2N(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</n>');
        H.Check(Cells.B_E1N_E2A(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>|Q=<q>\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.B_E1N_E2R(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1N_E2D(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e2 m="1" />');
        H.Check(Cells.B_E1N_T2N(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>');
        H.Check(Cells.B_E1N_T2A(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" />t2</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_E1N_T2R(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>|Q=<q />');
        H.Check(Cells.B_E1N_M1N(false), 'ok|2/EC/No/<n>\r\n  <e1 />\r\n  <!--m1-->\r\n</n>|mut=2/EC/No/<n>\r\n  <e1 m="1" />\r\n  <!--MUT-->\r\n</n>');
    end;

    [Test]
    procedure Create_B_E1N_2()
    begin
        H.Check(Cells.B_E1N_M1A(false), 'ok|2/EC/No/<n>\r\n  <e1 />\r\n  <!--m1-->\r\n</n>|mut=2/EC/No/<n>\r\n  <e1 m="1" />\r\n  <!--m1-->\r\n</n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.B_E1N_M1R(false), 'ok|2/EC/No/<n>\r\n  <e1 />\r\n  <!--m1-->\r\n</n>|mut=2/EC/No/<n>\r\n  <e1 m="1" />\r\n  <!--MUT-->\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1N_D1N(false), 'ok|2/ED/No/<n>\r\n  <e1 /><![CDATA[d1]]></n>|mut=2/ED/No/<n>\r\n  <e1 m="1" /><![CDATA[MUT]]></n>');
        H.Check(Cells.B_E1N_D1A(false), 'ok|2/ED/No/<n>\r\n  <e1 /><![CDATA[d1]]></n>|mut=2/ED/No/<n>\r\n  <e1 m="1" /><![CDATA[d1]]></n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.B_E1N_D1R(false), 'ok|2/ED/No/<n>\r\n  <e1 /><![CDATA[d1]]></n>|mut=2/ED/No/<n>\r\n  <e1 m="1" /><![CDATA[MUT]]></n>|Q=<q />');
        H.Check(Cells.B_E1N_I1N(false), 'ok|2/EP/No/<n>\r\n  <e1 />\r\n  <?i1 dd?>\r\n</n>|mut=2/EP/No/<n>\r\n  <e1 m="1" />\r\n  <?i1 MUT?>\r\n</n>');
        H.Check(Cells.B_E1N_I1A(false), 'ok|2/EP/No/<n>\r\n  <e1 />\r\n  <?i1 dd?>\r\n</n>|mut=2/EP/No/<n>\r\n  <e1 m="1" />\r\n  <?i1 dd?>\r\n</n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.B_E1N_I1R(false), 'ok|2/EP/No/<n>\r\n  <e1 />\r\n  <?i1 dd?>\r\n</n>|mut=2/EP/No/<n>\r\n  <e1 m="1" />\r\n  <?i1 MUT?>\r\n</n>|Q=<q />');
    end;

    [Test]
    procedure Create_B_E1N_3()
    begin
        H.Check(Cells.B_E1N_A1N(false), 'ok|1/E/No/<n a1="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a1="MUT">\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.B_E1N_A1A(false), 'ok|1/E/No/<n a1="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a1="v">\r\n  <e1 m="1" />\r\n</n>|Q=<q a1="MUT" />');
        H.Check(Cells.B_E1N_A1R(false), 'ok|1/E/No/<n a1="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a1="MUT">\r\n  <e1 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1N_same(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e1 />\r\n</n>');
        H.Check(Cells.B_E1N_same3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 m="1" />\r\n  <e1 />\r\n  <e1 />\r\n</n>');
        H.Check(Cells.B_E1N_sameX(false), 'ok|3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|mut=3/ETE/No/<n>\r\n  <e1 m="1" />x<e1 /></n>');
    end;

    [Test]
    procedure Create_B_E1A()
    begin
        H.Check(Cells.B_E1A_E2N(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e2 m="1" />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.B_E1A_E2A(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.B_E1A_T2N(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 />MUT</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.B_E1A_T2A(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 />t2</n>|Q=<q>\r\n  <e1 m="1" />MUT</q>');
        H.Check(Cells.B_E1A_same(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.B_E1A_same3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.B_E1A_sameX(false), 'ok|3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|mut=3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
    end;

    [Test]
    procedure Create_B_E1R()
    begin
        H.Check(Cells.B_E1R_E2N(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1R_E2A(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>|Q=<q>\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.B_E1R_T2N(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>|Q=<q />');
        H.Check(Cells.B_E1R_T2A(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" />t2</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_E1R_same(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e1 />\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1R_same3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 m="1" />\r\n  <e1 />\r\n  <e1 />\r\n</n>|Q=<q />');
        H.Check(Cells.B_E1R_sameX(false), 'ok|3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|mut=3/ETE/No/<n>\r\n  <e1 m="1" />x<e1 /></n>|Q=<q />');
    end;

    [Test]
    procedure Create_B_E1D()
    begin
        H.Check(Cells.B_E1D_same(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.B_E1D_same3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 />\r\n  <e1 />\r\n  <e1 />\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
        H.Check(Cells.B_E1D_sameX(false), 'ok|3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|mut=3/ETE/No/<n>\r\n  <e1 />x<e1 /></n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1" />');
    end;

    [Test]
    procedure Create_B_T1N_1()
    begin
        H.Check(Cells.B_T1N_E2N(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 m="1" /></n>');
        H.Check(Cells.B_T1N_E2A(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 /></n>|Q=<q>\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.B_T1N_E2R(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 m="1" /></n>|Q=<q />');
        H.Check(Cells.B_T1N_E2D(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 /></n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e2 m="1" />');
        H.Check(Cells.B_T1N_T2N(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>MUTMUT</n>');
        H.Check(Cells.B_T1N_T2A(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>MUTt2</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1N_T2R(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>MUTMUT</n>|Q=<q />');
        H.Check(Cells.B_T1N_M1N(false), 'ok|2/TC/No/<n>t1<!--m1--></n>|T1=t1|mut=2/TC/No/<n>MUT<!--MUT--></n>');
    end;

    [Test]
    procedure Create_B_T1N_2()
    begin
        H.Check(Cells.B_T1N_M1A(false), 'ok|2/TC/No/<n>t1<!--m1--></n>|T1=t1|mut=2/TC/No/<n>MUT<!--m1--></n>|Q=<q>\r\n  <!--MUT-->\r\n</q>');
        H.Check(Cells.B_T1N_M1R(false), 'ok|2/TC/No/<n>t1<!--m1--></n>|T1=t1|mut=2/TC/No/<n>MUT<!--MUT--></n>|Q=<q />');
        H.Check(Cells.B_T1N_D1N(false), 'ok|2/TD/No/<n>t1<![CDATA[d1]]></n>|T1=t1|mut=2/TD/No/<n>MUT<![CDATA[MUT]]></n>');
        H.Check(Cells.B_T1N_D1A(false), 'ok|2/TD/No/<n>t1<![CDATA[d1]]></n>|T1=t1|mut=2/TD/No/<n>MUT<![CDATA[d1]]></n>|Q=<q><![CDATA[MUT]]></q>');
        H.Check(Cells.B_T1N_D1R(false), 'ok|2/TD/No/<n>t1<![CDATA[d1]]></n>|T1=t1|mut=2/TD/No/<n>MUT<![CDATA[MUT]]></n>|Q=<q />');
        H.Check(Cells.B_T1N_I1N(false), 'ok|2/TP/No/<n>t1<?i1 dd?></n>|T1=t1|mut=2/TP/No/<n>MUT<?i1 MUT?></n>');
        H.Check(Cells.B_T1N_I1A(false), 'ok|2/TP/No/<n>t1<?i1 dd?></n>|T1=t1|mut=2/TP/No/<n>MUT<?i1 dd?></n>|Q=<q>\r\n  <?i1 MUT?>\r\n</q>');
        H.Check(Cells.B_T1N_I1R(false), 'ok|2/TP/No/<n>t1<?i1 dd?></n>|T1=t1|mut=2/TP/No/<n>MUT<?i1 MUT?></n>|Q=<q />');
    end;

    [Test]
    procedure Create_B_T1N_3()
    begin
        H.Check(Cells.B_T1N_A1N(false), 'ok|1/T/No/<n a1="v">t1</n>|T1=t1|mut=1/T/No/<n a1="MUT">MUT</n>');
        H.Check(Cells.B_T1N_A1A(false), 'ok|1/T/No/<n a1="v">t1</n>|T1=t1|mut=1/T/No/<n a1="v">MUT</n>|Q=<q a1="MUT" />');
        H.Check(Cells.B_T1N_A1R(false), 'ok|1/T/No/<n a1="v">t1</n>|T1=t1|mut=1/T/No/<n a1="MUT">MUT</n>|Q=<q />');
        H.Check(Cells.B_T1N_same(false), 'ok|2/TT/No/<n>t1t1</n>|T1=t1|mut=2/TT/No/<n>MUTt1</n>');
        H.Check(Cells.B_T1N_same3(false), 'ok|3/TTT/No/<n>t1t1t1</n>|T1=t1|mut=3/TTT/No/<n>MUTt1t1</n>');
        H.Check(Cells.B_T1N_sameX(false), 'ok|2/TT/No/<n>t1xt1x</n>|T1=t1x|mut=2/TT/No/<n>MUTt1x</n>');
    end;

    [Test]
    procedure Create_B_T1A()
    begin
        H.Check(Cells.B_T1A_E2N(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>t1<e2 m="1" /></n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1A_E2A(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>t1<e2 /></n>|Q=<q>MUT<e2 m="1" /></q>');
        H.Check(Cells.B_T1A_T2N(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>t1MUT</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1A_T2A(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>t1t2</n>|Q=<q>MUTMUT</q>');
        H.Check(Cells.B_T1A_same(false), 'ok|2/TT/No/<n>t1t1</n>|T1=t1|mut=2/TT/No/<n>t1t1</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1A_same3(false), 'ok|3/TTT/No/<n>t1t1t1</n>|T1=t1|mut=3/TTT/No/<n>t1t1t1</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1A_sameX(false), 'ok|2/TT/No/<n>t1xt1</n>|T1=t1|mut=2/TT/No/<n>t1xt1</n>|Q=<q>MUT</q>');
    end;

    [Test]
    procedure Create_B_T1R()
    begin
        H.Check(Cells.B_T1R_E2N(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 m="1" /></n>|Q=<q />');
        H.Check(Cells.B_T1R_E2A(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 /></n>|Q=<q>\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.B_T1R_T2N(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>MUTMUT</n>|Q=<q />');
        H.Check(Cells.B_T1R_T2A(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|T2=t2|mut=2/TT/No/<n>MUTt2</n>|Q=<q>MUT</q>');
        H.Check(Cells.B_T1R_same(false), 'ok|2/TT/No/<n>t1t1</n>|T1=t1|mut=2/TT/No/<n>MUTt1</n>|Q=<q />');
        H.Check(Cells.B_T1R_same3(false), 'ok|3/TTT/No/<n>t1t1t1</n>|T1=t1|mut=3/TTT/No/<n>MUTt1t1</n>|Q=<q />');
        H.Check(Cells.B_T1R_sameX(false), 'ok|2/TT/No/<n>t1xt1x</n>|T1=t1x|mut=2/TT/No/<n>MUTt1x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_B_parent()
    begin
        H.Check(Cells.B_parent_child(false), 'ok|2/EE/No/<n>\r\n  <e1>\r\n    <k1 />\r\n  </e1>\r\n  <x />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1">\r\n    <k1 />\r\n  </e1>\r\n  <x m="1" />\r\n</n>');
    end;

    [Test]
    procedure Create_T()
    begin
        H.Check(Cells.T_QE(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.T_QEr(false), 'ok|2/EE/No/<n>\r\n  <e2 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e2 />\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n</q>');
        H.Check(Cells.T_QQ(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <q>\r\n    <e1 />\r\n  </q>\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 />\r\n  <q>\r\n    <e1 m="1" />\r\n  </q>\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.T_QQ2(false), 'ok|2/EE/No/<n>\r\n  <q>\r\n    <e1 />\r\n  </q>\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <q>\r\n    <e1 m="1" />\r\n  </q>\r\n  <e1 />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.T_QQ3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <q>\r\n    <e1 />\r\n  </q>\r\n  <q>\r\n    <e1 />\r\n  </q>\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 />\r\n  <q>\r\n    <e1 m="1" />\r\n  </q>\r\n  <q>\r\n    <e1 />\r\n  </q>\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
    end;

    [Test]
    procedure Create_C_1()
    begin
        H.Check(Cells.C_E3(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n  <e3 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.C_E3A(false), 'ok|3/EEE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n  <e3 />\r\n</n>|mut=3/EEE/No/<n>\r\n  <e1 />\r\n  <e2 m="1" />\r\n  <e3 m="1" />\r\n</n>|Q=<q>\r\n  <e1 m="1" />\r\n</q>');
        H.Check(Cells.C_T3(false), 'ok|3/TTT/No/<n>t1t2t3</n>|T1=t1|T2=t2|T3=t3|mut=3/TTT/No/<n>MUTMUTMUT</n>');
        H.Check(Cells.C_T3A(false), 'ok|3/TTT/No/<n>t1t2t3</n>|T1=t1|T2=t2|T3=t3|mut=3/TTT/No/<n>t1MUTMUT</n>|Q=<q>MUT</q>');
        H.Check(Cells.C_T2x(false), 'ok|2/TT/No/<n>t1xt2</n>|T1=t1x|T2=t2|mut=2/TT/No/<n>MUTMUT</n>');
        H.Check(Cells.C_Tx2(false), 'ok|3/TET/No/<n>t1<e2 />x</n>|T1=t1|mut=3/TET/No/<n>MUT<e2 m="1" />x</n>');
        H.Check(Cells.C_Txy(false), 'ok|1/T/No/<n>t1xy</n>|T1=t1xy|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.C_Exy(false), 'ok|3/ETT/No/<n>\r\n  <e1 />xyt2</n>|T2=t2|mut=3/ETT/No/<n>\r\n  <e1 m="1" />xyMUT</n>');
    end;

    [Test]
    procedure Create_C_2()
    begin
        H.Check(Cells.C_ETE(false), 'ok|3/ETE/No/<n>\r\n  <e1 />t2<e3 /></n>|T2=t2|mut=3/ETE/No/<n>\r\n  <e1 m="1" />MUT<e3 m="1" /></n>');
        H.Check(Cells.C_EEEE(false), 'ok|4/EEEE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n  <e3 />\r\n  <e4 />\r\n</n>|mut=4/EEEE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 m="1" />\r\n  <e3 m="1" />\r\n  <e4 m="1" />\r\n</n>');
        H.Check(Cells.C_AEn(false), 'ok|2/ET/No/<n a1="v">\r\n  <e1 />t1</n>|T1=t1|mut=2/ET/No/<n a1="MUT">\r\n  <e1 m="1" />MUT</n>');
        H.Check(Cells.C_EAn(false), 'ok|1/E/No/<n a1="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a1="MUT">\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.C_EAT(false), 'ok|2/ET/No/<n a1="v">\r\n  <e1 />t1</n>|T1=t1|mut=2/ET/No/<n a1="MUT">\r\n  <e1 m="1" />MUT</n>');
        H.Check(Cells.C_AA(false), 'ok|0//Yes/<n a1="v" a2="v" />|mut=0//Yes/<n a1="MUT" a2="MUT" />');
        H.Check(Cells.C_AAs(false), 'ERR The requested operation cannot be performed in this context.|');
        H.Check(Cells.C_EAA(false), 'ok|1/E/No/<n a1="v" a2="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a1="MUT" a2="MUT">\r\n  <e1 m="1" />\r\n</n>');
    end;

    [Test]
    procedure Create_C_3()
    begin
        H.Check(Cells.C_EMDI(false), 'ok|4/ECDP/No/<n>\r\n  <e1 />\r\n  <!--m1--><![CDATA[d1]]><?i1 dd?></n>|mut=4/ECDP/No/<n>\r\n  <e1 m="1" />\r\n  <!--MUT--><![CDATA[MUT]]><?i1 MUT?></n>');
        H.Check(Cells.C_TMD(false), 'ok|3/TCD/No/<n>t1<!--m1--><![CDATA[d1]]></n>|T1=t1|mut=3/TCD/No/<n>MUT<!--MUT--><![CDATA[MUT]]></n>');
        H.Check(Cells.C_NE(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>');
        H.Check(Cells.C_EN(false), 'ok|2/EE/No/<n>\r\n  <e2 />\r\n  <e1 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e2 />\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.C_EL(false), 'ok|2/ET/No/<n>\r\n  <e1 />c</n>|LW=[c]|mut=2/ET/No/<n>\r\n  <e1 m="1" />c</n>');
        H.Check(Cells.C_ELE(false), 'ok|3/ETE/No/<n>\r\n  <e1 />c<e3 /></n>|LW=[c]|mut=3/ETE/No/<n>\r\n  <e1 m="1" />c<e3 m="1" /></n>');
        H.Check(Cells.C_ELL(false), 'ok|2/ET/No/<n>\r\n  <e1 />cc</n>|LW=[c]|mut=2/ET/No/<n>\r\n  <e1 m="1" />cc</n>');
        H.Check(Cells.C_LL(false), 'ok|1/T/No/<n>cc</n>|LW=[c]|mut=1/T/No/<n>cc</n>');
    end;

    [Test]
    procedure Create_C_4()
    begin
        H.Check(Cells.C_TL(false), 'ok|1/T/No/<n>t1c</n>|T1=t1c|LW=[c]|mut=1/T/No/<n>MUT</n>');
    end;

    [Test]
    procedure Create_L_1()
    begin
        H.Check(Cells.L_el1(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>');
        H.Check(Cells.L_el1x(false), 'ok|1/T/No/<n>&lt;ce /&gt;&lt;ce2 /&gt;z</n>|LW=[<ce />][<ce2 />][z]|mut=1/T/No/<n>&lt;ce /&gt;&lt;ce2 /&gt;z</n>');
        H.Check(Cells.L_el2(false), 'ok|1/T/No/<n>&lt;ce1 /&gt;&lt;ce2 /&gt;</n>|LW=[<ce1 />][<ce2 />]|mut=1/T/No/<n>&lt;ce1 /&gt;&lt;ce2 /&gt;</n>');
        H.Check(Cells.L_elat(false), 'ok|1/T/No/<n>&lt;ce z="1"&gt;in&lt;/ce&gt;</n>|LW=[<ce z="1">in</ce>]|mut=1/T/No/<n>&lt;ce z="1"&gt;in&lt;/ce&gt;</n>');
        H.Check(Cells.L_nest(false), 'ok|1/T/No/<n>&lt;ce&gt;\r\n  &lt;cf /&gt;\r\n  &lt;cg /&gt;\r\n&lt;/ce&gt;</n>|LW=[<ce>\r\n  <cf />\r\n  <cg />\r\n</ce>]|mut=1/T/No/<n>&lt;ce&gt;\r\n  &lt;cf /&gt;\r\n  &lt;cg /&gt;\r\n&lt;/ce&gt;</n>');
        H.Check(Cells.L_tx(false), 'ok|1/T/No/<n>c</n>|LW=[c]|mut=1/T/No/<n>c</n>');
        H.Check(Cells.L_cm(false), 'ok|1/T/No/<n>&lt;!--cm--&gt;</n>|LW=[<!--cm-->]|mut=1/T/No/<n>&lt;!--cm--&gt;</n>');
        H.Check(Cells.L_cd(false), 'ok|1/T/No/<n>&lt;![CDATA[cd]]&gt;</n>|LW=[<![CDATA[cd]]>]|mut=1/T/No/<n>&lt;![CDATA[cd]]&gt;</n>');
    end;

    [Test]
    procedure Create_L_2()
    begin
        H.Check(Cells.L_pi(false), 'ok|1/T/No/<n>&lt;?pi dd?&gt;</n>|LW=[<?pi dd?>]|mut=1/T/No/<n>&lt;?pi dd?&gt;</n>');
        H.Check(Cells.L_txt2(false), 'ok|1/T/No/<n>a&lt;!--cm--&gt;b</n>|LW=[a][<!--cm-->][b]|mut=1/T/No/<n>a&lt;!--cm--&gt;b</n>');
        H.Check(Cells.L_selE(false), 'ok|1/T/No/<n>&lt;ce /&gt;&lt;ce /&gt;</n>|LW=[<ce />][<ce />]|mut=1/T/No/<n>&lt;ce /&gt;&lt;ce /&gt;</n>');
        H.Check(Cells.L_selEt(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>');
        H.Check(Cells.L_selA(false), 'ok|1/T/No/<n>k="v"</n>|LW=[k="v"]|mut=1/T/No/<n>k="v"</n>');
        H.Check(Cells.L_selT(false), 'ok|1/T/No/<n>c</n>|LW=[c]|mut=1/T/No/<n>c</n>');
        H.Check(Cells.L_selNone(false), 'ok|0//Yes/<n />|LW=|mut=0//Yes/<n />');
        H.Check(Cells.L_desc(false), 'ok|1/T/No/<n>&lt;ce&gt;in&lt;/ce&gt;in</n>|LW=[<ce>in</ce>][in]|mut=1/T/No/<n>&lt;ce&gt;in&lt;/ce&gt;in</n>');
    end;

    [Test]
    procedure Create_L_3()
    begin
        H.Check(Cells.L_empty(false), 'ok|0//Yes/<n />|LW=|mut=0//Yes/<n />');
        H.Check(Cells.L_LThenX(false), 'ok|1/T/No/<n>&lt;ce /&gt;x</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;x</n>');
        H.Check(Cells.L_LThenEmpty(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>');
        H.Check(Cells.L_EmptyListEmpty(false), 'ok|0//No/<n></n>|LW=|mut=0//No/<n></n>');
        H.Check(Cells.L_EmptyListThenE(false), 'ok|1/E/No/<n>\r\n  <e3 />\r\n</n>|LW=|mut=1/E/No/<n>\r\n  <e3 m="1" />\r\n</n>');
        H.Check(Cells.L_doc(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 />');
    end;

    [Test]
    procedure Create_X_NMN()
    begin
        H.Check(Cells.X_NMN__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--m1-->\r\n</n>');
        H.Check(Cells.X_NMN_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--m1-->x</n>');
    end;

    [Test]
    procedure Create_X_NMA()
    begin
        H.Check(Cells.X_NMA__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--m1-->\r\n</n>|Q=<q>\r\n  <!--m1-->\r\n</q>');
        H.Check(Cells.X_NMA_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--m1-->x</n>|Q=<q>\r\n  <!--m1-->\r\n</q>');
    end;

    [Test]
    procedure Create_X_NMR()
    begin
        H.Check(Cells.X_NMR__(false), 'ok|1/C/No/<n>\r\n  <!--m1-->\r\n</n>|mut=1/C/No/<n>\r\n  <!--m1-->\r\n</n>|Q=<q />');
        H.Check(Cells.X_NMR_x(false), 'ok|2/CT/No/<n>\r\n  <!--m1-->x</n>|mut=2/CT/No/<n>\r\n  <!--m1-->x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_X_NDN()
    begin
        H.Check(Cells.X_NDN__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[d1]]></n>');
        H.Check(Cells.X_NDN_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[d1]]>x</n>');
    end;

    [Test]
    procedure Create_X_NDA()
    begin
        H.Check(Cells.X_NDA__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[d1]]></n>|Q=<q><![CDATA[d1]]></q>');
        H.Check(Cells.X_NDA_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[d1]]>x</n>|Q=<q><![CDATA[d1]]></q>');
    end;

    [Test]
    procedure Create_X_NDR()
    begin
        H.Check(Cells.X_NDR__(false), 'ok|1/D/No/<n><![CDATA[d1]]></n>|mut=1/D/No/<n><![CDATA[d1]]></n>|Q=<q />');
        H.Check(Cells.X_NDR_x(false), 'ok|2/DT/No/<n><![CDATA[d1]]>x</n>|mut=2/DT/No/<n><![CDATA[d1]]>x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_X_NIN()
    begin
        H.Check(Cells.X_NIN__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>');
        H.Check(Cells.X_NIN_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 dd?>x</n>');
    end;

    [Test]
    procedure Create_X_NIA()
    begin
        H.Check(Cells.X_NIA__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|Q=<q>\r\n  <?i1 dd?>\r\n</q>');
        H.Check(Cells.X_NIA_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 dd?>x</n>|Q=<q>\r\n  <?i1 dd?>\r\n</q>');
    end;

    [Test]
    procedure Create_X_NIR()
    begin
        H.Check(Cells.X_NIR__(false), 'ok|1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|mut=1/P/No/<n>\r\n  <?i1 dd?>\r\n</n>|Q=<q />');
        H.Check(Cells.X_NIR_x(false), 'ok|2/PT/No/<n>\r\n  <?i1 dd?>x</n>|mut=2/PT/No/<n>\r\n  <?i1 dd?>x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_X_NAN()
    begin
        H.Check(Cells.X_NAN__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="v" />');
        H.Check(Cells.X_NAN_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="v">x</n>');
    end;

    [Test]
    procedure Create_X_NAA()
    begin
        H.Check(Cells.X_NAA__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="v" />|Q=<q a1="v" />');
        H.Check(Cells.X_NAA_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="v">x</n>|Q=<q a1="v" />');
    end;

    [Test]
    procedure Create_X_NAR()
    begin
        H.Check(Cells.X_NAR__(false), 'ok|0//Yes/<n a1="v" />|mut=0//Yes/<n a1="v" />|Q=<q />');
        H.Check(Cells.X_NAR_x(false), 'ok|1/T/No/<n a1="v">x</n>|mut=1/T/No/<n a1="v">x</n>|Q=<q />');
    end;

    [Test]
    procedure Create_X_1()
    begin
        H.Check(Cells.X_3NMN(false), 'ok|2/EC/No/<n>\r\n  <e1 />\r\n  <!--m2-->\r\n</n>|mut=2/EC/No/<n>\r\n  <e1 m="1" />\r\n  <!--m2-->\r\n</n>');
        H.Check(Cells.X_3NMNt(false), 'ok|2/TC/No/<n>t1<!--m2--></n>|T1=t1|mut=2/TC/No/<n>MUT<!--m2--></n>');
        H.Check(Cells.X_3NMA(false), 'ok|2/EC/No/<n>\r\n  <e1 />\r\n  <!--m2-->\r\n</n>|mut=2/EC/No/<n>\r\n  <e1 m="1" />\r\n  <!--m2-->\r\n</n>|Q=<q>\r\n  <!--m2-->\r\n</q>');
        H.Check(Cells.X_3NMAt(false), 'ok|2/TC/No/<n>t1<!--m2--></n>|T1=t1|mut=2/TC/No/<n>MUT<!--m2--></n>|Q=<q>\r\n  <!--m2-->\r\n</q>');
        H.Check(Cells.X_3NDN(false), 'ok|2/ED/No/<n>\r\n  <e1 /><![CDATA[d2]]></n>|mut=2/ED/No/<n>\r\n  <e1 m="1" /><![CDATA[d2]]></n>');
        H.Check(Cells.X_3NDNt(false), 'ok|2/TD/No/<n>t1<![CDATA[d2]]></n>|T1=t1|mut=2/TD/No/<n>MUT<![CDATA[d2]]></n>');
        H.Check(Cells.X_3NDA(false), 'ok|2/ED/No/<n>\r\n  <e1 /><![CDATA[d2]]></n>|mut=2/ED/No/<n>\r\n  <e1 m="1" /><![CDATA[d2]]></n>|Q=<q><![CDATA[d2]]></q>');
        H.Check(Cells.X_3NDAt(false), 'ok|2/TD/No/<n>t1<![CDATA[d2]]></n>|T1=t1|mut=2/TD/No/<n>MUT<![CDATA[d2]]></n>|Q=<q><![CDATA[d2]]></q>');
    end;

    [Test]
    procedure Create_X_2()
    begin
        H.Check(Cells.X_3NIN(false), 'ok|2/EP/No/<n>\r\n  <e1 />\r\n  <?i2 dd?>\r\n</n>|mut=2/EP/No/<n>\r\n  <e1 m="1" />\r\n  <?i2 dd?>\r\n</n>');
        H.Check(Cells.X_3NINt(false), 'ok|2/TP/No/<n>t1<?i2 dd?></n>|T1=t1|mut=2/TP/No/<n>MUT<?i2 dd?></n>');
        H.Check(Cells.X_3NIA(false), 'ok|2/EP/No/<n>\r\n  <e1 />\r\n  <?i2 dd?>\r\n</n>|mut=2/EP/No/<n>\r\n  <e1 m="1" />\r\n  <?i2 dd?>\r\n</n>|Q=<q>\r\n  <?i2 dd?>\r\n</q>');
        H.Check(Cells.X_3NIAt(false), 'ok|2/TP/No/<n>t1<?i2 dd?></n>|T1=t1|mut=2/TP/No/<n>MUT<?i2 dd?></n>|Q=<q>\r\n  <?i2 dd?>\r\n</q>');
        H.Check(Cells.X_3NAN(false), 'ok|1/E/No/<n a2="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a2="v">\r\n  <e1 m="1" />\r\n</n>');
        H.Check(Cells.X_3NANt(false), 'ok|1/T/No/<n a2="v">t1</n>|T1=t1|mut=1/T/No/<n a2="v">MUT</n>');
        H.Check(Cells.X_3NAA(false), 'ok|1/E/No/<n a2="v">\r\n  <e1 />\r\n</n>|mut=1/E/No/<n a2="v">\r\n  <e1 m="1" />\r\n</n>|Q=<q a2="v" />');
        H.Check(Cells.X_3NAAt(false), 'ok|1/T/No/<n a2="v">t1</n>|T1=t1|mut=1/T/No/<n a2="v">MUT</n>|Q=<q a2="v" />');
    end;

    [Test]
    procedure Create_X_3()
    begin
        H.Check(Cells.X_3NTN(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|mut=2/ET/No/<n>\r\n  <e1 m="1" />t2</n>');
        H.Check(Cells.X_3NTNt(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|mut=2/TT/No/<n>MUTt2</n>');
        H.Check(Cells.X_3NTA(false), 'ok|2/ET/No/<n>\r\n  <e1 />t2</n>|mut=2/ET/No/<n>\r\n  <e1 m="1" />t2</n>|Q=<q>t2</q>');
        H.Check(Cells.X_3NTAt(false), 'ok|2/TT/No/<n>t1t2</n>|T1=t1|mut=2/TT/No/<n>MUTt2</n>|Q=<q>t2</q>');
        H.Check(Cells.X_3NEN(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>');
        H.Check(Cells.X_3NENt(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 /></n>');
        H.Check(Cells.X_3NEA(false), 'ok|2/EE/No/<n>\r\n  <e1 />\r\n  <e2 />\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1" />\r\n  <e2 />\r\n</n>|Q=<q>\r\n  <e2 />\r\n</q>');
        H.Check(Cells.X_3NEAt(false), 'ok|2/TE/No/<n>t1<e2 /></n>|T1=t1|mut=2/TE/No/<n>MUT<e2 /></n>|Q=<q>\r\n  <e2 />\r\n</q>');
    end;

    [Test]
    procedure Create_X_4()
    begin
        H.Check(Cells.X_EKN(false), 'ok|1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1">c<ce /></e1>\r\n</n>');
        H.Check(Cells.X_EKA(false), 'ok|1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|Q=<q>\r\n  <e1 m="1">c<ce /></e1>\r\n</q>');
        H.Check(Cells.X_EKR(false), 'ok|1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1">c<ce /></e1>\r\n</n>|Q=<q />');
        H.Check(Cells.X_EKD(false), 'ok|1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=1/E/No/<n>\r\n  <e1>c<ce /></e1>\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1">c<ce /></e1>');
        H.Check(Cells.X_T0(false), 'ok|1/T/No/<n></n>|T1=|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.X_T0e(false), 'ok|1/T/No/<n></n>|T1=|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.X_T0x(false), 'ok|1/T/No/<n>x</n>|T1=x|mut=1/T/No/<n>MUT</n>');
        H.Check(Cells.X_ET0(false), 'ok|2/ET/No/<n>\r\n  <e1 /></n>|T1=|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>');
    end;

    [Test]
    procedure Create_X_5()
    begin
        H.Check(Cells.X_T0T(false), 'ok|2/TT/No/<n>t2</n>|T1=|T2=t2|mut=2/TT/No/<n>MUTMUT</n>');
        H.Check(Cells.X_ET0x(false), 'ok|2/ET/No/<n>\r\n  <e1 />x</n>|T1=x|mut=2/ET/No/<n>\r\n  <e1 m="1" />MUT</n>');
        H.Check(Cells.X_Ens(false), 'ok|1/E/No/<n>\r\n  <e1 xmlns="urn:x" />\r\n</n>|mut=1/E/No/<n>\r\n  <e1 m="1" xmlns="urn:x" />\r\n</n>');
        H.Check(Cells.X_Ens2(false), 'ok|2/ET/No/<n>\r\n  <e1 xmlns="urn:x" />t2</n>|T2=t2|mut=2/ET/No/<n>\r\n  <e1 m="1" xmlns="urn:x" />MUT</n>');
        H.Check(Cells.X_Eat(false), 'ok|2/ET/No/<n>\r\n  <e1 z="1" />x</n>|mut=2/ET/No/<n>\r\n  <e1 z="1" m="1" />x</n>');
    end;

    [Test]
    procedure Create_X_EKN()
    begin
        H.Check(Cells.X_EKN_same(false), 'ok|2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1">c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>');
    end;

    [Test]
    procedure Create_X_EKA()
    begin
        H.Check(Cells.X_EKA_same(false), 'ok|2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|Q=<q>\r\n  <e1 m="1">c<ce /></e1>\r\n</q>');
    end;

    [Test]
    procedure Create_X_EKR()
    begin
        H.Check(Cells.X_EKR_same(false), 'ok|2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=2/EE/No/<n>\r\n  <e1 m="1">c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|Q=<q />');
    end;

    [Test]
    procedure Create_X_EKD()
    begin
        H.Check(Cells.X_EKD_same(false), 'ok|2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|mut=2/EE/No/<n>\r\n  <e1>c<ce /></e1>\r\n  <e1>c<ce /></e1>\r\n</n>|Doc=<?xml version="1.0" encoding="utf-16"?>\r\n<e1 m="1">c<ce /></e1>');
    end;

    [Test]
    procedure Create_Y_1()
    begin
        H.Check(Cells.Y_Lce(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>');
        H.Check(Cells.Y_Llive(false), 'ok|1/T/No/<n>c</n>|LW=[c]|mut=1/T/No/<n>c</n>');
        H.Check(Cells.Y_Lrem(false), 'ok|1/T/No/<n>c</n>|LW=[c]|mut=1/T/No/<n>c</n>');
        H.Check(Cells.Y_LdescE(false), 'ok|1/T/No/<n>&lt;ce /&gt;</n>|LW=[<ce />]|mut=1/T/No/<n>&lt;ce /&gt;</n>');
        H.Check(Cells.Y_LNsX(false), 'ok|2/ET/No/<n>\r\n  <e1 />urn:x&lt;ce /&gt;</n>|LW=[<ce />]|mut=2/ET/No/<n>\r\n  <e1 m="1" />urn:x&lt;ce /&gt;</n>');
        H.Check(Cells.Y_LescT(false), 'ok|1/T/No/<n>a&amp;lt;b&amp;amp;c&amp;gt;d</n>|LW=[a&lt;b&amp;c&gt;d]|mut=1/T/No/<n>a&amp;lt;b&amp;amp;c&amp;gt;d</n>');
        H.Check(Cells.Y_LescE(false), 'ok|1/T/No/<n>&lt;ce z="x&amp;quot;y&amp;amp;&amp;lt;&amp;gt;''q"&gt;a&amp;lt;b&amp;amp;&lt;/ce&gt;</n>|LW=[<ce z="x&quot;y&amp;&lt;&gt;''q">a&lt;b&amp;</ce>]|mut=1/T/No/<n>&lt;ce z="x&amp;quot;y&amp;amp;&amp;lt;&amp;gt;''q"&gt;a&amp;lt;b&amp;amp;&lt;/ce&gt;</n>');
        H.Check(Cells.Y_LescD(false), 'ok|1/T/No/<n>&lt;![CDATA[a&lt;b&amp;]]]]&gt;</n>|LW=[<![CDATA[a<b&]]]]>]|mut=1/T/No/<n>&lt;![CDATA[a&lt;b&amp;]]]]&gt;</n>');
    end;

    [Test]
    procedure Create_Y_2()
    begin
        H.Check(Cells.Y_LescC(false), 'ok|1/T/No/<n>&lt;!--a&lt;b&amp;--&gt;</n>|LW=[<!--a<b&-->]|mut=1/T/No/<n>&lt;!--a&lt;b&amp;--&gt;</n>');
        H.Check(Cells.Y_LescA(false), 'ok|1/T/No/<n>k="a&amp;quot;b&amp;amp;&amp;lt;&amp;gt;"</n>|LW=[k="a&quot;b&amp;&lt;&gt;"]|mut=1/T/No/<n>k="a&amp;quot;b&amp;amp;&amp;lt;&amp;gt;"</n>');
        H.Check(Cells.Y_LescNs(false), 'ok|1/T/No/<n>&lt;ce xmlns="urn:x" /&gt;</n>|LW=[<ce xmlns="urn:x" />]|mut=1/T/No/<n>&lt;ce xmlns="urn:x" /&gt;</n>');
        H.Check(Cells.Y_LescPre(false), 'ok|1/T/No/<n>&lt;ce xmlns="urn:x"&gt;\r\n  &lt;cf xmlns="urn:y" /&gt;\r\n&lt;/ce&gt;</n>|LW=[<ce xmlns="urn:x">\r\n  <cf xmlns="urn:y" />\r\n</ce>]|mut=1/T/No/<n>&lt;ce xmlns="urn:x"&gt;\r\n  &lt;cf xmlns="urn:y" /&gt;\r\n&lt;/ce&gt;</n>');
        H.Check(Cells.Y_LescNL(false), 'ok|1/T/No/<n>a&lt;e /&gt;</n>|LW=[a][][<e />]|mut=1/T/No/<n>a&lt;e /&gt;</n>');
        H.Check(Cells.Y_LescEmptyT(false), 'ok|0//No/<n></n>|LW=[]|mut=0//No/<n></n>');
    end;

}
