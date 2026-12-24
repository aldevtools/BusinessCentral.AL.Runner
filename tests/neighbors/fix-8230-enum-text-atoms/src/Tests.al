codeunit 50150 "EA Tests"
{
    Subtype = Test;

    var
        Fill: Codeunit "EA Fill";

    [Test]
    procedure WT_t00()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_WT(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure WT_t01()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t02()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'ORDER');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t03()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '''Order''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t04()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '"Order"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t05()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ' Order ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t06()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ''' Order ''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t07()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Mock Document');
        Check(P.Filter.GetFilter(DocType), 'Mock Document');
        Check(Walk_WT(P), '3');
        P.Close();
    end;

    [Test]
    procedure WT_t08()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'mock document');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t09()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'MOCK DOCUMENT');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t10()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '''Mock Document''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t11()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '"Mock Document"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t12()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ' Mock Document ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t13()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Mock');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t14()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'mock');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t15()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '''Mock''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t16()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '"Mock"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t17()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ' Mock ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t18()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Blanket Order');
        Check(P.Filter.GetFilter(DocType), 'Blanket Order');
        Check(Walk_WT(P), '4');
        P.Close();
    end;

    [Test]
    procedure WT_t19()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'blanket order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t20()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order|Quote');
        Check(P.Filter.GetFilter(DocType), 'Order|Quote');
        Check(Walk_WT(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t21()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order|');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_WT(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure WT_t22()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '|Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_WT(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure WT_t23()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order||Quote');
        Check(P.Filter.GetFilter(DocType), 'Order|Quote');
        Check(Walk_WT(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t24()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '|');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t25()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ' | ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t26()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '||');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t27()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order | Quote');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t28()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'order|quote');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t29()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '''Order''|''Quote''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t30()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '<>Order');
        Check(P.Filter.GetFilter(DocType), '<>1');
        Check(Walk_WT(P), '1,3,4,5');
        P.Close();
    end;

    [Test]
    procedure WT_t31()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Quote..Order');
        Check(P.Filter.GetFilter(DocType), '0..1');
        Check(Walk_WT(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t32()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t33()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, ' ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t34()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t35()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order|Quote');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_WT(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure WT_t36()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Quote|=Order');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_WT(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure WT_t37()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '>Order');
        Check(P.Filter.GetFilter(DocType), 'Mock Document|Blanket Order');
        Check(Walk_WT(P), '3,4');
        P.Close();
    end;

    [Test]
    procedure WT_t38()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '>=Order');
        Check(P.Filter.GetFilter(DocType), 'Order|Mock Document|Blanket Order');
        Check(Walk_WT(P), '2,3,4,6');
        P.Close();
    end;

    [Test]
    procedure WT_t39()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '<Order');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_WT(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure WT_t40()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '<=Order');
        Check(P.Filter.GetFilter(DocType), 'Quote|Order');
        Check(Walk_WT(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t41()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order..');
        Check(P.Filter.GetFilter(DocType), '1..');
        Check(Walk_WT(P), '2,3,4,6');
        P.Close();
    end;

    [Test]
    procedure WT_t42()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '..Order');
        Check(P.Filter.GetFilter(DocType), '..1');
        Check(Walk_WT(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t43()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '*');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t44()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'O*');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_t45()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order&<>Quote');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_WT(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure WT_t46()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '(Order)');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_WT(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t00()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_LD(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure LD_t01()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t02()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'ORDER');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t03()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '''Order''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t04()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '"Order"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t05()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ' Order ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t06()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ''' Order ''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t07()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Mock Document');
        Check(P.Filter.GetFilter(DocType), 'Mock Document');
        Check(Walk_LD(P), '3');
        P.Close();
    end;

    [Test]
    procedure LD_t08()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'mock document');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t09()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'MOCK DOCUMENT');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t10()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '''Mock Document''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t11()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '"Mock Document"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t12()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ' Mock Document ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t13()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Mock');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t14()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'mock');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t15()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '''Mock''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t16()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '"Mock"');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t17()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ' Mock ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t18()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Blanket Order');
        Check(P.Filter.GetFilter(DocType), 'Blanket Order');
        Check(Walk_LD(P), '4');
        P.Close();
    end;

    [Test]
    procedure LD_t19()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'blanket order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t20()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order|Quote');
        Check(P.Filter.GetFilter(DocType), 'Order|Quote');
        Check(Walk_LD(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t21()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order|');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_LD(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure LD_t22()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '|Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_LD(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure LD_t23()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order||Quote');
        Check(P.Filter.GetFilter(DocType), 'Order|Quote');
        Check(Walk_LD(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t24()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '|');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t25()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ' | ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t26()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '||');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t27()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order | Quote');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t28()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'order|quote');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t29()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '''Order''|''Quote''');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t30()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        Check(P.Filter.GetFilter(DocType), '<>1');
        Check(Walk_LD(P), '1,3,4,5');
        P.Close();
    end;

    [Test]
    procedure LD_t31()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Quote..Order');
        Check(P.Filter.GetFilter(DocType), '0..1');
        Check(Walk_LD(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t32()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t33()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, ' ');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t34()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t35()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '=Order|Quote');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_LD(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure LD_t36()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Quote|=Order');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_LD(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure LD_t37()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '>Order');
        Check(P.Filter.GetFilter(DocType), 'Mock Document|Blanket Order');
        Check(Walk_LD(P), '3,4');
        P.Close();
    end;

    [Test]
    procedure LD_t38()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '>=Order');
        Check(P.Filter.GetFilter(DocType), 'Order|Mock Document|Blanket Order');
        Check(Walk_LD(P), '2,3,4,6');
        P.Close();
    end;

    [Test]
    procedure LD_t39()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<Order');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        Check(Walk_LD(P), '1,5');
        P.Close();
    end;

    [Test]
    procedure LD_t40()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<=Order');
        Check(P.Filter.GetFilter(DocType), 'Quote|Order');
        Check(Walk_LD(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t41()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order..');
        Check(P.Filter.GetFilter(DocType), '1..');
        Check(Walk_LD(P), '2,3,4,6');
        P.Close();
    end;

    [Test]
    procedure LD_t42()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '..Order');
        Check(P.Filter.GetFilter(DocType), '..1');
        Check(Walk_LD(P), '1,2,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t43()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '*');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t44()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'O*');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure LD_t45()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order&<>Quote');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk_LD(P), '2,6');
        P.Close();
    end;

    [Test]
    procedure LD_t46()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '(Order)');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk_LD(P), '1,2,3,4,5,6');
        P.Close();
    end;

    local procedure Walk_WT(var P: TestPage "EA WT") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure Walk_LD(var P: TestPage "EA LD") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
