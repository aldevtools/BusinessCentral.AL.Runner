// JsonObject.ReadFromYaml: every document of the 22 rules of the probe codeunit 77482 "JSON Yaml Reader Rules", one test each.
// The number is the place of the document in its rule. Every value was observed on Business Central 28.5 in Docker.
codeunit 78670 "YRD Tests"
{
    Subtype = Test;

    [Test]
    procedure FlowPlainFirstCharacter_01()
    begin
        Read('{a: |}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_02()
    begin
        Read('{a: >b}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_03()
    begin
        Read('{|a: 1}', '{"|a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_04()
    begin
        Read('{%a: 1}', '{"%a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_05()
    begin
        Read('{@a: 1}', '{"@a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_06()
    begin
        Read('{`a: 1}', '{"`a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_07()
    begin
        Read('{a: ?b}', '{"a":"?b"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_08()
    begin
        Read('{?a: 1}', '{"?a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_09()
    begin
        Read('{:a: 1}', '{":a":"1"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_10()
    begin
        Read('{a: :b}', '{"a":":b"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_11()
    begin
        Read('{a: b?c}', '{"a":"b?c"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_12()
    begin
        Read('{a: b?}', '{"a":"b?"}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_13()
    begin
        Read('{a: [|, >, %]}', '{"a":["|",">","%"]}');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_14()
    begin
        Read('{a: |}<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_15()
    begin
        Read('{a: &x |}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_16()
    begin
        Read('{a: "b"|}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_17()
    begin
        Read('a: |b', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_18()
    begin
        Read('a: @b', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_19()
    begin
        Read('a: `b', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainFirstCharacter_20()
    begin
        Read('a: %b', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_01()
    begin
        Read('{a: [-]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_02()
    begin
        Read('{a: [-,1]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_03()
    begin
        Read('{a: -}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_04()
    begin
        Read('{a: [--]}', '{"a":["--"]}');
    end;

    [Test]
    procedure FlowDashAlone_05()
    begin
        Read('{a: [-1, -b]}', '{"a":["-1","-b"]}');
    end;

    [Test]
    procedure FlowDashAlone_06()
    begin
        Read('{a: [- 1]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_07()
    begin
        Read('{-: 1}', '{"-":"1"}');
    end;

    [Test]
    procedure FlowDashAlone_08()
    begin
        Read('{a: [-[1]]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_09()
    begin
        Read('{-}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_10()
    begin
        Read('{ - }', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowDashAlone_11()
    begin
        Read('{- : 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowColonWithoutBlank_01()
    begin
        Read('{"a":1}', '{"a":"1"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_02()
    begin
        Read('{''a'':b}', '{"a":"b"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_03()
    begin
        Read('{"a"::b}', '{"a":":b"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_04()
    begin
        Read('{a:b}', '{"a:b":null}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_05()
    begin
        Read('{a:b: 1}', '{"a:b":"1"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_06()
    begin
        Read('{a:,b: 1}', '{"a":null,"b":"1"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_07()
    begin
        Read('{a: 1, "b":c, d:e}', '{"a":"1","b":"c","d:e":null}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_08()
    begin
        Read('{[1]:b}', '{"(Collection)":"b"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_09()
    begin
        Read('{{a: 1}:b}', '{"(Collection)":"b"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_10()
    begin
        Read('{"a" :b}', '{"a":"b"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_11()
    begin
        Read('{"a":[1]}', '{"a":["1"]}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_12()
    begin
        Read('{a:[1]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowColonWithoutBlank_13()
    begin
        Read('{a:"b"}', '{"a:\"b\"":null}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_14()
    begin
        Read('{"a":}', '{"a":null}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_15()
    begin
        Read('{a:}', '{"a:":null}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_16()
    begin
        Read('{a: [b:c, "d":e]}', '{"a":["b:c",{"d":"e"}]}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_17()
    begin
        Read('{a: {},:  "b": 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowColonWithoutBlank_18()
    begin
        Read('{a: {}, "b": :c}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowColonWithoutBlank_19()
    begin
        Read('{a: "q", b: :c}', '{"a":"q","b":":c"}');
    end;

    [Test]
    procedure FlowColonWithoutBlank_20()
    begin
        Read('[1]: :c', '{"(Collection)":"c"}');
    end;

    [Test]
    procedure FlowColonEmptyKey_01()
    begin
        Read('{: 1}', '{"":"1"}');
    end;

    [Test]
    procedure FlowColonEmptyKey_02()
    begin
        Read('{:}', '{":":null}');
    end;

    [Test]
    procedure FlowColonEmptyKey_03()
    begin
        Read('{: }', '{"":null}');
    end;

    [Test]
    procedure FlowColonEmptyKey_04()
    begin
        Read('{:,a: 1}', '{"":null,"a":"1"}');
    end;

    [Test]
    procedure FlowColonEmptyKey_05()
    begin
        Read('{: ~}', '{"":null}');
    end;

    [Test]
    procedure FlowColonEmptyKey_06()
    begin
        Read('{a: [: 1]}', '{"a":[{"":"1"}]}');
    end;

    [Test]
    procedure FlowColonEmptyKey_07()
    begin
        Read('{a: 1, : 2}', '{"a":"1","":"2"}');
    end;

    [Test]
    procedure FlowColonEmptyKey_08()
    begin
        Read('{ : [1]}', '{"":["1"]}');
    end;

    [Test]
    procedure FlowColonEmptyKey_09()
    begin
        Read(': 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_01()
    begin
        Read('{''y'' a}', '{"y":"a"}');
    end;

    [Test]
    procedure FlowMappingMissingComma_02()
    begin
        Read('{''y''a, b}', '{"y":"a","b":null}');
    end;

    [Test]
    procedure FlowMappingMissingComma_03()
    begin
        Read('{"y""z"}', '{"y":"z"}');
    end;

    [Test]
    procedure FlowMappingMissingComma_04()
    begin
        Read('{''y''<L>z}', '{"y":"z"}');
    end;

    [Test]
    procedure FlowMappingMissingComma_05()
    begin
        Read('{''y'' z: 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_06()
    begin
        Read('{[1] b}', '{"(Collection)":null,"b":null}');
    end;

    [Test]
    procedure FlowMappingMissingComma_07()
    begin
        Read('{a: [1] b}', '{"a":["1"],"b":null}');
    end;

    [Test]
    procedure FlowMappingMissingComma_08()
    begin
        Read('{a: ''b'' ''c''}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_09()
    begin
        Read('{''a'' ''b'' ''c''}', '{"a":"b","c":null}');
    end;

    [Test]
    procedure FlowMappingMissingComma_10()
    begin
        Read('{''a'': 1 ''b'': 2}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_11()
    begin
        Read('{a: [''b'' c]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_12()
    begin
        Read('{a: {b: 1} {c: 2}}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_13()
    begin
        Read('{[1] [2]}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowMappingMissingComma_14()
    begin
        Read('{? a ''b''}', '{"a ''b''":null}');
    end;

    [Test]
    procedure FlowMappingMissingComma_15()
    begin
        Read('{''a'' ~}', '{"a":null}');
    end;

    [Test]
    procedure NullWordAsKey_01()
    begin
        Read('? ~', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_02()
    begin
        Read('? ~<L>: 1', '{"~":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_03()
    begin
        Read('? null<L>: 1', '{"null":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_04()
    begin
        Read('? null', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_05()
    begin
        Read('? ''~''', '{"~":null}');
    end;

    [Test]
    procedure NullWordAsKey_06()
    begin
        Read('{~}', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_07()
    begin
        Read('{~: 1}', '{"~":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_08()
    begin
        Read('{null}', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_09()
    begin
        Read('{null, a: 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_10()
    begin
        Read('{? ~ : 1}', '{"~":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_11()
    begin
        Read('a: {? null : 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_12()
    begin
        Read('a: {? b : 1}', '{"a":{"b":"1"}}');
    end;

    [Test]
    procedure NullWordAsKey_13()
    begin
        Read('null: 1', '{"null":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_14()
    begin
        Read('~:', '{"~":null}');
    end;

    [Test]
    procedure NullWordAsKey_15()
    begin
        Read('? {~}<L>: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_16()
    begin
        Read('? {~: 1}<L>: 1', '{"(Collection)":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_17()
    begin
        Read('? - ~<L>: 1', '{"(Collection)":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_18()
    begin
        Read('? !!str ~', 'FYamlBadFormat');
    end;

    [Test]
    procedure NullWordAsKey_19()
    begin
        Read('? !!str ~<L>: 1', '{"~":"1"}');
    end;

    [Test]
    procedure NullWordAsKey_20()
    begin
        Read('? !!str a', '{"a":null}');
    end;

    [Test]
    procedure NullWordAsKey_21()
    begin
        Read('&x ~: 1<L>b: *x', '{"~":"1","b":"~"}');
    end;

    [Test]
    procedure CommentWithoutBlank_01()
    begin
        Read('a: "x"#c', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_02()
    begin
        Read('a: "x" #c', '{"a":"x"}');
    end;

    [Test]
    procedure CommentWithoutBlank_03()
    begin
        Read('a: ''x''#c', '{"a":"x"}');
    end;

    [Test]
    procedure CommentWithoutBlank_04()
    begin
        Read('a: ''x'' #c', '{"a":"x"}');
    end;

    [Test]
    procedure CommentWithoutBlank_05()
    begin
        Read('a: [1]#c', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_06()
    begin
        Read('a: [1] #c', '{"a":["1"]}');
    end;

    [Test]
    procedure CommentWithoutBlank_07()
    begin
        Read('a: {b: 1}#c', '{"a":{"b":"1"}}');
    end;

    [Test]
    procedure CommentWithoutBlank_08()
    begin
        Read('a: [1,#c<L> 2]', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_09()
    begin
        Read('a: [1, #c<L> 2]', '{"a":["1","2"]}');
    end;

    [Test]
    procedure CommentWithoutBlank_10()
    begin
        Read('a: [1 #c<L> ,2]', '{"a":["1","2"]}');
    end;

    [Test]
    procedure CommentWithoutBlank_11()
    begin
        Read('a: [#c<L> 1]', '{"a":["1"]}');
    end;

    [Test]
    procedure CommentWithoutBlank_12()
    begin
        Read('a: |#c<L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_13()
    begin
        Read('a: | #c<L> x', '{"a":"x"}');
    end;

    [Test]
    procedure CommentWithoutBlank_14()
    begin
        Read('a: >#c<L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_15()
    begin
        Read('a: |-#c<L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_16()
    begin
        Read('a: x#c', '{"a":"x#c"}');
    end;

    [Test]
    procedure CommentWithoutBlank_17()
    begin
        Read('a: *b#c', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentWithoutBlank_18()
    begin
        Read('a: 1<L>#c', '{"a":"1"}');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_01()
    begin
        Read('a #c<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_02()
    begin
        Read('a<L>#c<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_03()
    begin
        Read('a #c<L>''b'': 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_04()
    begin
        Read('a: 1 #c<L>b: 2', '{"a":"1","b":"2"}');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_05()
    begin
        Read('a: 1<L>#c<L>b: 2', '{"a":"1","b":"2"}');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_06()
    begin
        Read('a: x #c<L>  y', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_07()
    begin
        Read('a: x<L>  #c<L>  y', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_08()
    begin
        Read('- a #c<L>- b', 'FInvalidJsonType');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_09()
    begin
        Read('a: [x #c<L> y]', 'FYamlBadFormat');
    end;

    [Test]
    procedure CommentBetweenPlainScalars_10()
    begin
        Read('a: [x, #c<L> y]', '{"a":["x","y"]}');
    end;

    [Test]
    procedure PlainKeyOverLines_01()
    begin
        Read('a<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainKeyOverLines_02()
    begin
        Read('a<L> b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainKeyOverLines_03()
    begin
        Read('k: a<L>  b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainKeyOverLines_04()
    begin
        Read('''a<L> b'': 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainKeyOverLines_05()
    begin
        Read('"a<L> b": 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainKeyOverLines_06()
    begin
        Read('{a<L> b: 1}', '{"a b":"1"}');
    end;

    [Test]
    procedure PlainKeyOverLines_07()
    begin
        Read('{''a<L> b'': 1}', '{"a b":"1"}');
    end;

    [Test]
    procedure PlainKeyOverLines_08()
    begin
        Read('? a<L> b<L>: 1', '{"a b":"1"}');
    end;

    [Test]
    procedure PlainValueWithColon_01()
    begin
        Read('a: b: c', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_02()
    begin
        Read('a: b:', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_03()
    begin
        Read('a: ''b'': c', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_04()
    begin
        Read('a: "b": c', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_05()
    begin
        Read('- a: b: c', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_06()
    begin
        Read('a: b :c', '{"a":"b :c"}');
    end;

    [Test]
    procedure PlainValueWithColon_07()
    begin
        Read('a: b:c', '{"a":"b:c"}');
    end;

    [Test]
    procedure PlainValueWithColon_08()
    begin
        Read('a: x *b: c', '{"a":"x *b: c"}');
    end;

    [Test]
    procedure PlainValueWithColon_09()
    begin
        Read('a: [1]: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_10()
    begin
        Read('a: &x b: c', 'FYamlBadFormat');
    end;

    [Test]
    procedure PlainValueWithColon_11()
    begin
        Read('a: !!str b: c', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_01()
    begin
        Read('?a: 1', '{"?a":"1"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_02()
    begin
        Read(':a: 1', '{":a":"1"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_03()
    begin
        Read('-a: 1', '{"-a":"1"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_04()
    begin
        Read('a: ?b', '{"a":"?b"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_05()
    begin
        Read('a: :b', '{"a":":b"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_06()
    begin
        Read('a: -b', '{"a":"-b"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_07()
    begin
        Read('a: ?', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_08()
    begin
        Read('a: :', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_09()
    begin
        Read('a: -', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_10()
    begin
        Read('a:<L>- ?b<L>- :c<L>- -d', '{"a":["?b",":c","-d"]}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_11()
    begin
        Read('a: ["q"]<L>b: :x', '{"a":["q"],"b":":x"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_12()
    begin
        Read('a: "q"<L>b: :x', '{"a":"q","b":":x"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_13()
    begin
        Read('a: [1]<L>b: :x', '{"a":["1"],"b":":x"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_14()
    begin
        Read('a: [1]<L>b: c<L>d: :x', '{"a":["1"],"b":"c","d":":x"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_15()
    begin
        Read('a: ::b', '{"a":"::b"}');
    end;

    [Test]
    procedure BlockPlainFirstCharacter_16()
    begin
        Read('a: [q]<L>b: ::x', '{"a":["q"],"b":"::x"}');
    end;

    [Test]
    procedure QuotedLineIndentation_01()
    begin
        Read('a: "x<L>y"', 'FYamlBadFormat');
    end;

    [Test]
    procedure QuotedLineIndentation_02()
    begin
        Read('a: "x<L> y"', '{"a":"x y"}');
    end;

    [Test]
    procedure QuotedLineIndentation_03()
    begin
        Read('a: ''x<L>y''', '{"a":"x y"}');
    end;

    [Test]
    procedure QuotedLineIndentation_04()
    begin
        Read('a: ''x<L> y''', '{"a":"x y"}');
    end;

    [Test]
    procedure QuotedLineIndentation_05()
    begin
        Read('a: "x<L><L> y"', '{"a":"x\ny"}');
    end;

    [Test]
    procedure QuotedLineIndentation_06()
    begin
        Read('a: "x<L><L>y"', 'FYamlBadFormat');
    end;

    [Test]
    procedure QuotedLineIndentation_07()
    begin
        Read('a:<L>  b: "x<L>  y"', 'FYamlBadFormat');
    end;

    [Test]
    procedure QuotedLineIndentation_08()
    begin
        Read('a:<L>  b: ''x<L>  y''', '{"a":{"b":"x y"}}');
    end;

    [Test]
    procedure QuotedLineIndentation_09()
    begin
        Read('a:<L>  b: "x<L>   y"', '{"a":{"b":"x y"}}');
    end;

    [Test]
    procedure QuotedLineIndentation_10()
    begin
        Read('a:<L>  b: ''x<L>y''', '{"a":{"b":"x y"}}');
    end;

    [Test]
    procedure QuotedLineIndentation_11()
    begin
        Read('a:<L>- "x<L>y"', 'FYamlBadFormat');
    end;

    [Test]
    procedure QuotedLineIndentation_12()
    begin
        Read('a:<L>- ''x<L>y''', '{"a":["x y"]}');
    end;

    [Test]
    procedure QuotedLineIndentation_13()
    begin
        Read('a:<L>- "x<L> y"', '{"a":["x y"]}');
    end;

    [Test]
    procedure QuotedLineIndentation_14()
    begin
        Read('{a: "x<L>y"}', '{"a":"x y"}');
    end;

    [Test]
    procedure QuotedLineIndentation_15()
    begin
        Read('a: {b: "x<L>y"}', 'FYamlBadFormat');
    end;

    [Test]
    procedure QuotedLineIndentation_16()
    begin
        Read('a: {b: ''x<L>y''}', '{"a":{"b":"x y"}}');
    end;

    [Test]
    procedure QuotedLineIndentation_17()
    begin
        Read('a: ["x<L> y"]', '{"a":["x y"]}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_01()
    begin
        Read('a: [x<L>y]', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_02()
    begin
        Read('a: [x<L> y]', '{"a":["x y"]}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_03()
    begin
        Read('a: [x,<L>y]', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_04()
    begin
        Read('a: [<L>x]', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_05()
    begin
        Read('a: [x<L>]', '{"a":["x"]}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_06()
    begin
        Read('{a: x<L>y}', '{"a":"x y"}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_07()
    begin
        Read('{a: x<L> y}', '{"a":"x y"}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_08()
    begin
        Read('a:<L>  b: [x<L>  y]', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_09()
    begin
        Read('a:<L>  b: [x<L>   y]', '{"a":{"b":["x y"]}}');
    end;

    [Test]
    procedure FlowPlainLineIndentation_10()
    begin
        Read('a:<L>  b: {c: x<L> y}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_11()
    begin
        Read('a:<L>  b: {c: x,<L> d: y}', 'FYamlBadFormat');
    end;

    [Test]
    procedure FlowPlainLineIndentation_12()
    begin
        Read('a: {b<L>: 1}', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_01()
    begin
        Read('%<L>---<L>a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_02()
    begin
        Read('%A<L>---<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_03()
    begin
        Read('%A b c<L>---<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_04()
    begin
        Read('%A #c<L>---<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_05()
    begin
        Read('%A', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_06()
    begin
        Read('%A.b<L>---<L>a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_07()
    begin
        Read('%-A<L>---<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_09()
    begin
        Read('% A<L>---<L>a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_10()
    begin
        Read('%YAML 1.2<L>---<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_11()
    begin
        Read('%YAML 1.2', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_12()
    begin
        Read('%A b<L>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure DirectiveNames_13()
    begin
        Read('a: 1<L>%A', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_14()
    begin
        Read('a: 1<L>%A<L>---<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_15()
    begin
        Read('a: 1<L>...<L>%A<L>---<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure DirectiveNames_16()
    begin
        Read(' %A: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_01()
    begin
        Read('a: |<L>b', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_02()
    begin
        Read('a: |<L>b: 1', '{"a":"","b":"1"}');
    end;

    [Test]
    procedure BlockScalarAsKey_03()
    begin
        Read('a: ><L>b', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_04()
    begin
        Read('a: |<L> x<L>b', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_05()
    begin
        Read('a: |<L> x<L>b: 1', '{"a":"x\n","b":"1"}');
    end;

    [Test]
    procedure BlockScalarAsKey_06()
    begin
        Read('a: |<L>- b', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_07()
    begin
        Read('a:<L>  b: |<L>  c', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarAsKey_08()
    begin
        Read('a:<L>  b: |<L>  c: 1', '{"a":{"b":"","c":"1"}}');
    end;

    [Test]
    procedure BlockScalarAsKey_09()
    begin
        Read('a:<L>- |<L>- b', '{"a":["","b"]}');
    end;

    [Test]
    procedure BlockScalarAsKey_10()
    begin
        Read('- |<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_01()
    begin
        Read('a: |<L>   <L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_02()
    begin
        Read('a: |<L>  <L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_03()
    begin
        Read('a: |<L> <L> x', '{"a":"\nx"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_04()
    begin
        Read('a: |<L><L> x', '{"a":"\nx"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_05()
    begin
        Read('a: |<L>    <L>  x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_06()
    begin
        Read('a: |<L>   <L>  x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_07()
    begin
        Read('a: ><L>   <L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_08()
    begin
        Read('a: ><L>  <L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_09()
    begin
        Read('a: ><L> <L> x', '{"a":"\nx"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_10()
    begin
        Read('a: ><L><L> x', '{"a":"\nx"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_11()
    begin
        Read('a: |<L> x<L>   <L> y', '{"a":"x\n  \ny"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_12()
    begin
        Read('a: ><L> x<L>   <L> y', '{"a":"x\n  \ny"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_13()
    begin
        Read('a: |2<L>   <L>  x', '{"a":" \nx"}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_14()
    begin
        Read('a: |<L>   <L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_15()
    begin
        Read('a: ><L>   <L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_16()
    begin
        Read('a: |<L>   ', '{"a":""}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_17()
    begin
        Read('a: |<L>  <L>', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_18()
    begin
        Read('a: |<L> <L>', '{"a":""}');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_19()
    begin
        Read('a: ><L>  <L>', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_20()
    begin
        Read('a: ><L> <L>', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarFirstLineIndentation_21()
    begin
        Read('a: |-<L>   <L>', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_01()
    begin
        Read('a: |<L><T>x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_02()
    begin
        Read('a: |<L> <T>x', '{"a":"\tx"}');
    end;

    [Test]
    procedure BlockScalarTab_03()
    begin
        Read('a: |<L> x<L><T>y', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_04()
    begin
        Read('a: |<L> x<L> <T>y', '{"a":"x\n\ty"}');
    end;

    [Test]
    procedure BlockScalarTab_05()
    begin
        Read('a: ><L> <T>x', '{"a":"\tx"}');
    end;

    [Test]
    procedure BlockScalarTab_06()
    begin
        Read('a: ><L><T>x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_07()
    begin
        Read('a: |<L><T><L> x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_08()
    begin
        Read('a: |1<L><T>x', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarTab_09()
    begin
        Read('a: |<L>  x<L> <T>y', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_01()
    begin
        Read('|<L>x', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_02()
    begin
        Read('--- |<L>x<L>...', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_03()
    begin
        Read('--- |<L> x<L>...<L>', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_04()
    begin
        Read('|<L> x<L>---<L>a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_05()
    begin
        Read('><L>x<L>y', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_06()
    begin
        Read('|<L> x<L>y', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_07()
    begin
        Read('a: |<L> x<L>...', '{"a":"x\n"}');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_08()
    begin
        Read('a: |<L> x<L>...<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_09()
    begin
        Read('a: |<L> ...', '{"a":"..."}');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_10()
    begin
        Read('a: |<L>...', '{"a":""}');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_11()
    begin
        Read('- |<L> x<L>...<L>', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_12()
    begin
        Read('|<L>...', 'FInvalidJsonType');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_13()
    begin
        Read('|<L>...<L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockScalarDocumentLevel_14()
    begin
        Read('a: |<L>...b', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_01()
    begin
        Read('<T>a: 1', '{"a":"1"}');
    end;

    [Test]
    procedure TabBeforeNode_02()
    begin
        Read('a: 1<L><T>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_03()
    begin
        Read('a:<L><T>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_04()
    begin
        Read('a:<L><T>- 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_05()
    begin
        Read('a:<L> <T>b: 1', '{"a":{"b":"1"}}');
    end;

    [Test]
    procedure TabBeforeNode_06()
    begin
        Read('a:<L>  b: 1<L> <T>c: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_07()
    begin
        Read('a:<L>  b: 1<L>  <T>c: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_08()
    begin
        Read('a: 1<L> <T>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_09()
    begin
        Read('a:<L>- <T>b: 1', '{"a":[{"b":"1"}]}');
    end;

    [Test]
    procedure TabBeforeNode_10()
    begin
        Read('a:<L>-<T>b', '{"a":["b"]}');
    end;

    [Test]
    procedure TabBeforeNode_11()
    begin
        Read('a:<T>b', '{"a":"b"}');
    end;

    [Test]
    procedure TabBeforeNode_12()
    begin
        Read('a: <T> b', '{"a":"b"}');
    end;

    [Test]
    procedure TabBeforeNode_13()
    begin
        Read('a: 1<L><T>', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_14()
    begin
        Read('a: 1<L><T>#c', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_15()
    begin
        Read('a: 1<L><T><L>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_16()
    begin
        Read('a:<L>- 1<L><T>- 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_17()
    begin
        Read('a:<L><T>b', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_18()
    begin
        Read('a: [<L><T>1]', '{"a":["1"]}');
    end;

    [Test]
    procedure TabBeforeNode_19()
    begin
        Read('a: [1,<L><T>2]', '{"a":["1","2"]}');
    end;

    [Test]
    procedure TabBeforeNode_20()
    begin
        Read('a: <L><T>', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_21()
    begin
        Read('a:<L><T><L>b: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_22()
    begin
        Read('a: |<L><T><L>', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_23()
    begin
        Read('-<L><T>', 'FYamlBadFormat');
    end;

    [Test]
    procedure TabBeforeNode_25()
    begin
        Read('a:<L>- b<L> <T>- c', '{"a":["b - c"]}');
    end;

    [Test]
    procedure BlockColonEmptyKey_01()
    begin
        Read(': 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_02()
    begin
        Read(':', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_03()
    begin
        Read(': 1<L>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_04()
    begin
        Read('a: 1<L>: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_05()
    begin
        Read('a: 1<L>: 2<L>b: 3', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_06()
    begin
        Read('a:<L>  b: 1<L>: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_07()
    begin
        Read(' : 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_08()
    begin
        Read(': a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_09()
    begin
        Read(':<L>  a: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_10()
    begin
        Read(':<L>- 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_11()
    begin
        Read('? ''''<L>: 1', '{"":"1"}');
    end;

    [Test]
    procedure BlockColonEmptyKey_12()
    begin
        Read('? <L>: 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_13()
    begin
        Read('a:<L>  : 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_14()
    begin
        Read('a:<L>- : 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_15()
    begin
        Read(': 1<L>: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_16()
    begin
        Read(': - 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure BlockColonEmptyKey_17()
    begin
        Read('? k<L>:', '{"k":null}');
    end;

    [Test]
    procedure BlockColonEmptyKey_18()
    begin
        Read('? k<L>: 1', '{"k":"1"}');
    end;

    [Test]
    procedure BlockColonEmptyKey_19()
    begin
        Read('? - k<L>: 1', '{"(Collection)":"1"}');
    end;

    [Test]
    procedure BlockColonEmptyKey_20()
    begin
        Read('? - k<L>:', '{"(Collection)":null}');
    end;

    [Test]
    procedure BlockColonEmptyKey_21()
    begin
        Read('a:<L>  ? - k<L>  : 1', '{"a":{"(Collection)":"1"}}');
    end;

    [Test]
    procedure DocumentEndLineRest_01()
    begin
        Read('a: 1<L>...', '{"a":"1"}');
    end;

    [Test]
    procedure DocumentEndLineRest_02()
    begin
        Read('a: 1<L>... #c', '{"a":"1"}');
    end;

    [Test]
    procedure DocumentEndLineRest_03()
    begin
        Read('a: 1<L>...#c', 'FYamlBadFormat');
    end;

    [Test]
    procedure DocumentEndLineRest_04()
    begin
        Read('a: 1<L>... b', 'FYamlBadFormat');
    end;

    [Test]
    procedure DocumentEndLineRest_05()
    begin
        Read('a: 1<L>...b', 'FYamlBadFormat');
    end;

    [Test]
    procedure DocumentEndLineRest_06()
    begin
        Read('a: 1<L>... <T>', '{"a":"1"}');
    end;

    [Test]
    procedure DocumentEndLineRest_07()
    begin
        Read('a: 1<L>...<L>...', '{"a":"1"}');
    end;

    [Test]
    procedure DocumentEndLineRest_08()
    begin
        Read('a: 1<L>...<L>...<L>...<L>', '{"a":"1"}');
    end;

    [Test]
    procedure DocumentEndLineRest_09()
    begin
        Read('a: 1<L>...<L>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure DocumentEndLineRest_10()
    begin
        Read('a: 1<L>...<L>---<L>b: 2', 'FYamlBadFormat');
    end;

    [Test]
    procedure DocumentEndLineRest_11()
    begin
        Read('---<L>...<L>...', 'FInvalidJsonType');
    end;

    [Test]
    procedure DocumentEndLineRest_12()
    begin
        Read('...', 'FInvalidJsonType');
    end;

    [Test]
    procedure DocumentEndLineRest_13()
    begin
        Read('...<L>', 'FInvalidJsonType');
    end;

    [Test]
    procedure DocumentEndLineRest_14()
    begin
        Read('... #c', 'FInvalidJsonType');
    end;

    [Test]
    procedure DocumentEndLineRest_15()
    begin
        Read('a:<L>...', '{"a":null}');
    end;

    [Test]
    procedure DocumentEndLineRest_16()
    begin
        Read('a: 1<L> ...', '{"a":"1 ..."}');
    end;

    [Test]
    procedure DocumentEndLineRest_17()
    begin
        Read('--- ...<L>', 'FInvalidJsonType');
    end;

    [Test]
    procedure AnchorPosition_01()
    begin
        Read('a: &x - 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure AnchorPosition_02()
    begin
        Read('a: &x<L>- 1<L>b: *x', '{"a":["1"],"b":["1"]}');
    end;

    [Test]
    procedure AnchorPosition_03()
    begin
        Read('&x a: 1<L>b: *x', '{"a":"1","b":"a"}');
    end;

    [Test]
    procedure AnchorPosition_04()
    begin
        Read('a: &x<L>  b: 1<L>c: *x', '{"a":{"b":"1"},"c":{"b":"1"}}');
    end;

    [Test]
    procedure AnchorPosition_05()
    begin
        Read('a: &x', '{"a":null}');
    end;

    [Test]
    procedure AnchorPosition_06()
    begin
        Read('a: &x<L>b: *x', '{"a":null,"b":null}');
    end;

    [Test]
    procedure AnchorPosition_07()
    begin
        Read('a: &x 1<L>b: [*x, *x]', '{"a":"1","b":["1","1"]}');
    end;

    [Test]
    procedure AnchorPosition_08()
    begin
        Read('a: &x 1<L>b: {c: *x}', '{"a":"1","b":{"c":"1"}}');
    end;

    [Test]
    procedure AnchorPosition_09()
    begin
        Read('a: &x 1<L>*x : 2', '{"a":"1","1":"2"}');
    end;

    [Test]
    procedure AnchorPosition_10()
    begin
        Read('a: &x k<L>? *x<L>: 2', '{"a":"k","k":"2"}');
    end;

    [Test]
    procedure AnchorPosition_11()
    begin
        Read('a: &x &y 1', 'FYamlBadFormat');
    end;

    [Test]
    procedure AnchorPosition_12()
    begin
        Read('a: *x', 'FYamlBadFormat');
    end;

    local procedure Read(Src: Text; Expected: Text)
    var
        JO: JsonObject;
        Actual: Text;
        Lf: Char;
        Tab: Char;
    begin
        Lf := 10;
        Tab := 9;
        Src := Src.Replace('<L>', Format(Lf)).Replace('<T>', Format(Tab));
        ClearLastError();
        if JO.ReadFromYaml(Src) then
            JO.WriteTo(Actual)
        else
            Actual := 'F' + GetLastErrorCode();
        Expected := Expected.Replace('<T>', '\t');
        if Actual <> Expected then
            Error('expected %1 but was %2', Expected, Actual);
    end;
}

// main refuses these; they stand apart, because a refusal flags the tests that run after it in the same codeunit.
codeunit 78671 "YRD Refused on Main"
{
    Subtype = Test;

    [Test]
    procedure TabBeforeNode_24()
    begin
        Read('a:<L>  <T>- b', '{"a":["b"]}');
    end;

    local procedure Read(Src: Text; Expected: Text)
    var
        JO: JsonObject;
        Actual: Text;
        Lf: Char;
        Tab: Char;
    begin
        Lf := 10;
        Tab := 9;
        Src := Src.Replace('<L>', Format(Lf)).Replace('<T>', Format(Tab));
        ClearLastError();
        if JO.ReadFromYaml(Src) then
            JO.WriteTo(Actual)
        else
            Actual := 'F' + GetLastErrorCode();
        Expected := Expected.Replace('<T>', '\t');
        if Actual <> Expected then
            Error('expected %1 but was %2', Expected, Actual);
    end;
}
