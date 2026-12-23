codeunit 50104 "MG Globals Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "MG Cfg";
        Out: Text;
        Assert: Codeunit Assert;
        Want: Text;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_P_H()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_Q_A_H', 'P', 'Q', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_Q_R_H', 'P', 'Q', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_Q_EQ_H', 'P', 'Q', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_Q_EC_H', 'P', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_C_A_H', 'P', 'C', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_C_R_H', 'P', 'C', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_C_EQ_H', 'P', 'C', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_C_EC_H', 'P', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_B_A_H', 'P', 'B', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_B_R_H', 'P', 'B', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_B_EQ_H', 'P', 'B', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('P_B_EC_H', 'P', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_P_L()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_Q_A_L', 'P', 'Q', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_Q_R_L', 'P', 'Q', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_Q_EQ_L', 'P', 'Q', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_Q_EC_L', 'P', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_C_A_L', 'P', 'C', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_C_R_L', 'P', 'C', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_C_EQ_L', 'P', 'C', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_C_EC_L', 'P', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_B_A_L', 'P', 'B', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_B_R_L', 'P', 'B', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_B_EQ_L', 'P', 'B', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('P_B_EC_L', 'P', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_P_F()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_Q_A_F', 'P', 'Q', 'A');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_Q_R_F', 'P', 'Q', 'R');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_Q_EQ_F', 'P', 'Q', 'EQ');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_Q_EC_F', 'P', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_C_A_F', 'P', 'C', 'A');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_C_R_F', 'P', 'C', 'R');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_C_EQ_F', 'P', 'C', 'EQ');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_C_EC_F', 'P', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_B_A_F', 'P', 'B', 'A');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_B_R_F', 'P', 'B', 'R');
        Want := 'E=HERR code=Dialog trace=P.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_B_EQ_F', 'P', 'B', 'EQ');
        Want := 'E=HERR code=Dialog trace=P.q,P.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('P_B_EC_F', 'P', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_X_H()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_Q_A_H', 'X', 'Q', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_Q_R_H', 'X', 'Q', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_Q_EQ_H', 'X', 'Q', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_Q_EC_H', 'X', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1H('X_C_A_H', 'X', 'C', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('X_C_R_H', 'X', 'C', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1H('X_C_EQ_H', 'X', 'C', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1H('X_C_EC_H', 'X', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1H('X_B_A_H', 'X', 'B', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_B_R_H', 'X', 'B', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1H('X_B_EQ_H', 'X', 'B', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1H('X_B_EC_H', 'X', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_X_L()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_Q_A_L', 'X', 'Q', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_Q_R_L', 'X', 'Q', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_Q_EQ_L', 'X', 'Q', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_Q_EC_L', 'X', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1L('X_C_A_L', 'X', 'C', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('X_C_R_L', 'X', 'C', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1L('X_C_EQ_L', 'X', 'C', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1L('X_C_EC_L', 'X', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1L('X_B_A_L', 'X', 'B', 'A');
        Want := 'E=The page cannot be closed at this time. code=FormCloseNotAllowed trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_B_R_L', 'X', 'B', 'R');
        Want := 'E=Unhandled UI: Message boomQ code=MissingUIHandler trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1L('X_B_EQ_L', 'X', 'B', 'EQ');
        Want := 'E=One or more errors occurred while closing the page.\\boomC code=TestWrapped trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1L('X_B_EC_L', 'X', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H1')]
    procedure Globals_X_F()
    begin
        Seed();
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_Q_A_F', 'X', 'Q', 'A');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_Q_R_F', 'X', 'Q', 'R');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_Q_EQ_F', 'X', 'Q', 'EQ');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_Q_EC_F', 'X', 'Q', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1F('X_C_A_F', 'X', 'C', 'A');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('X_C_R_F', 'X', 'C', 'R');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SO dict=SO cu=SO json={"k1":"S","k2":"O"}';
        R1F('X_C_EQ_F', 'X', 'C', 'EQ');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOC dict=SOC cu=SOC json={"k1":"S","k2":"O","k3":"C"}';
        R1F('X_C_EC_F', 'X', 'C', 'EC');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1F('X_B_A_F', 'X', 'B', 'A');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_B_R_F', 'X', 'B', 'R');
        Want := 'E=HERR code=Dialog trace=X.q | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQ dict=SOQ cu=SOQ json={"k1":"S","k2":"O","k3":"Q"}';
        R1F('X_B_EQ_F', 'X', 'B', 'EQ');
        Want := 'E=HERR code=Dialog trace=X.q,X.c | page int=0 text= rec=// tmp= list= dict= arr= cu= json={} | ext int=0 text= rec=// tmp= list= dict= arr= cu= json={} | own list=SO dict=SO cu=SO json={"k1":"S","k2":"O"} | xown list=SOQC dict=SOQC cu=SOQC json={"k1":"S","k2":"O","k3":"Q","k4":"C"}';
        R1F('X_B_EC_F', 'X', 'B', 'EC');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [ModalPageHandler]
    procedure H1(var T: TestPage "MG Globals")
    begin
        if Cfg.Ok() then
            T.OK().Invoke()
        else
            Error('HERR');
    end;

    local procedure R1H(Name: Text; Owner: Text; Where: Text; Close: Text)
    var
        P: Page "MG Globals";
        L: List of [Text];
        D: Dictionary of [Integer, Text];
        J: JsonObject;
        C: Codeunit "MG Counter";
        XL: List of [Text];
        XD: Dictionary of [Integer, Text];
        XJ: JsonObject;
        XC: Codeunit "MG Counter";
        S: Text;
    begin
        Cfg.Globals(Owner, Where, Close, false);
        Clear(L);
        Clear(D);
        Clear(J);
        Clear(C);
        P.Share(L, D, J, C);
        P.XShare(XL, XD, XJ, XC);
        P.Change('S');
        P.XChange('S');
        ClearLastError();
        asserterror P.RunModal();
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' trace=' + Cfg.Trace();
        S += ' | page ' + P.Dump() + ' | ext ' + P.XDump() + ' | own ' + Own(L, D, J, C) + ' | xown ' + Own(XL, XD, XJ, XC);
        Done(Name, S);
    end;

    local procedure R1L(Name: Text; Owner: Text; Where: Text; Close: Text)
    var
        P: Page "MG Globals";
        L: List of [Text];
        D: Dictionary of [Integer, Text];
        J: JsonObject;
        C: Codeunit "MG Counter";
        XL: List of [Text];
        XD: Dictionary of [Integer, Text];
        XJ: JsonObject;
        XC: Codeunit "MG Counter";
        S: Text;
    begin
        Cfg.Globals(Owner, Where, Close, false);
        Clear(L);
        Clear(D);
        Clear(J);
        Clear(C);
        P.Share(L, D, J, C);
        P.XShare(XL, XD, XJ, XC);
        P.Change('S');
        P.XChange('S');
        P.LookupMode(true);
        ClearLastError();
        asserterror P.RunModal();
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' trace=' + Cfg.Trace();
        S += ' | page ' + P.Dump() + ' | ext ' + P.XDump() + ' | own ' + Own(L, D, J, C) + ' | xown ' + Own(XL, XD, XJ, XC);
        Done(Name, S);
    end;

    local procedure R1F(Name: Text; Owner: Text; Where: Text; Close: Text)
    var
        P: Page "MG Globals";
        L: List of [Text];
        D: Dictionary of [Integer, Text];
        J: JsonObject;
        C: Codeunit "MG Counter";
        XL: List of [Text];
        XD: Dictionary of [Integer, Text];
        XJ: JsonObject;
        XC: Codeunit "MG Counter";
        S: Text;
    begin
        Cfg.Globals(Owner, Where, Close, false);
        Clear(L);
        Clear(D);
        Clear(J);
        Clear(C);
        P.Share(L, D, J, C);
        P.XShare(XL, XD, XJ, XC);
        P.Change('S');
        P.XChange('S');
        ClearLastError();
        asserterror Below(P);
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' trace=' + Cfg.Trace();
        S += ' | page ' + P.Dump() + ' | ext ' + P.XDump() + ' | own ' + Own(L, D, J, C) + ' | xown ' + Own(XL, XD, XJ, XC);
        Done(Name, S);
    end;

    local procedure R1K(Name: Text; Owner: Text; Where: Text; Close: Text)
    var
        P: Page "MG Globals";
        L: List of [Text];
        D: Dictionary of [Integer, Text];
        J: JsonObject;
        C: Codeunit "MG Counter";
        XL: List of [Text];
        XD: Dictionary of [Integer, Text];
        XJ: JsonObject;
        XC: Codeunit "MG Counter";
        S: Text;
    begin
        Cfg.Globals(Owner, Where, Close, true);
        Clear(L);
        Clear(D);
        Clear(J);
        Clear(C);
        P.Share(L, D, J, C);
        P.XShare(XL, XD, XJ, XC);
        P.Change('S');
        P.XChange('S');
        ClearLastError();
        asserterror begin
            P.RunModal();
            Error('NOERR');
        end;
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' trace=' + Cfg.Trace();
        S += ' | page ' + P.Dump() + ' | ext ' + P.XDump() + ' | own ' + Own(L, D, J, C) + ' | xown ' + Own(XL, XD, XJ, XC);
        Done(Name, S);
    end;

    local procedure Below(var P: Page "MG Globals")
    begin
        P.RunModal();
    end;

    local procedure Own(L: List of [Text]; D: Dictionary of [Integer, Text]; J: JsonObject; C: Codeunit "MG Counter"): Text
    var
        S: Text;
        V: Text;
        K: Integer;
        T: Text;
    begin
        S := 'list=';
        foreach V in L do
            S += V;
        S += ' dict=';
        foreach K in D.Keys() do
            S += D.Get(K);
        J.WriteTo(T);
        exit(S + ' cu=' + C.Get() + ' json=' + T);
    end;

    local procedure Seed()
    var
        R: Record "MG Row";
    begin
        Out := '';
        R.DeleteAll();
        R."No." := '1';
        R.Insert();
        Commit();
    end;

    local procedure Done(Name: Text; S: Text)
    begin
        if S <> Want then
            Out += Name + ': ' + S + '; ';
    end;
}
