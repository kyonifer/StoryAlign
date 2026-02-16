//
//  NestedTagsTests.swift
//  StoryAlign
//
//  Created by Rich Waters on 2/15/26.
//

import Foundation
import XCTest
@testable import StoryAlignCore
import SwiftSoup

class NestedTagsTests: XCTestCase {
    let session = try! buildTestSession(cfg: .init(modelFile: "", granularity: .word, granularityExpansion: .scope(.sentence)))
    var tagger:XHTMLTagger { XHTMLTagger(session: session) }

    func testSimpleNestedTagging() throws {
        let xml = """
            <p>This is a sentence with a few words in it.</p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">This </span>is </span>a </span>sentence </span>with </span>a </span>few </span>words </span>in </span>it.</span></span>
                </p>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    
    func testComplexNestedTagging() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
               <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2">(I didn’t know that then.) That was a time, though, before he withdrew from the last of such informal Staff-like roles. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3">He tried to be kind to me. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4">I remember we skirted Embassytown’s edges and I saw for the first time the scale of the enormous throats that delivered biorigging and supplies to us. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5">They flexed, wet and warm ends of siphons extending kilometres beyond our boundaries. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
               </p>
            </body>
            </html>
"""
        
/*
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
              <head/>
              <body>
                <p class="indent">
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1"><span id="chapter_one-sentence0"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Bren </span>escorted </span>me, </span>with </span>no </span>one </span>else, </span>no </span>shiftparents, </span>though </span>he </span>had </span>no </span>official </span>role </span>in </span>Embassytown. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2"><span id="chapter_one-sentence1"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">(I </span>didn’t </span>know </span>that </span>then.) </span></span><span id="chapter_one-sentence2"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22">That </span>was </span>a </span>time, </span>though, </span>before </span>he </span>withdrew </span>from </span>the </span>last </span>of </span>such </span>informal </span>Staff-like </span>roles. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3"><span id="chapter_one-sentence3"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38">He </span>tried </span>to </span>be </span>kind </span>to </span>me. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4"><span id="chapter_one-sentence4"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45">I </span>remember </span>we </span>skirted </span>Embassytown’s </span>edges </span>and </span>I </span>saw </span>for </span>the </span>first </span>time </span>the </span>scale </span>of </span>the </span>enormous </span>throats </span>that </span>delivered </span>biorigging </span>and </span>supplies </span>to </span>us. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5"><span id="chapter_one-sentence5"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71">They </span>flexed, </span>wet </span>and </span>warm </span>ends </span>of </span>siphons </span>extending </span>kilometres </span>beyond </span>our </span>boundaries. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6"><span id="chapter_one-sentence6"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84">I </span>saw </span>other </span>craft </span>over </span>the </span>city: </span>some </span>biorigged, </span>some </span>old </span>Terretech, </span>some </span>chimerical.</span></span></span>
                </p>
              </body>
            </html>
            """
*/
        
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
          <head/>
          <body>
            <p class="indent">
              <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Bren </span>escorted </span>me, </span>with </span>no </span>one </span>else, </span>no </span>shiftparents, </span>though </span>he </span>had </span>no </span>official </span>role </span>in </span>Embassytown. </span></span></span>
              <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2"><span id="chapter_one-sentence1"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">(I </span>didn’t </span>know </span>that </span>then.) </span></span><span id="chapter_one-sentence2"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22">That </span>was </span>a </span>time, </span>though, </span>before </span>he </span>withdrew </span>from </span>the </span>last </span>of </span>such </span>informal </span>Staff-like </span>roles. </span></span></span>
              <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38">He </span>tried </span>to </span>be </span>kind </span>to </span>me. </span></span></span>
              <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45">I </span>remember </span>we </span>skirted </span>Embassytown’s </span>edges </span>and </span>I </span>saw </span>for </span>the </span>first </span>time </span>the </span>scale </span>of </span>the </span>enormous </span>throats </span>that </span>delivered </span>biorigging </span>and </span>supplies </span>to </span>us. </span></span></span>
              <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71">They </span>flexed, </span>wet </span>and </span>warm </span>ends </span>of </span>siphons </span>extending </span>kilometres </span>beyond </span>our </span>boundaries. </span></span></span>
              <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84">I </span>saw </span>other </span>craft </span>over </span>the </span>city: </span>some </span>biorigged, </span>some </span>old </span>Terretech, </span>some </span>chimerical.</span></span></span>
            </p>
          </body>
        </html>
        """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedWhitepace4() throws {
        let xml = TestInputStrings.whiteSpace4
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.4"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">They </span>were </span>paying </span>him </span>a </span>peppercorn </span>retainer </span>and </span>keeping </span>his </span>access </span>accounts </span>live, </span>with </span>a </span>view </span>to </span>ultimately </span>publishing </span></span><i>Forked </i></span><i>Tongues: </i></span><i>The </i></span><i>SocioPsychoLinguistics </i></span><i>of </i></span><i>the </i></span><i>Ariekei</i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">.</span></span></span></span>
                </p>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedSoftPageBreaks() throws {
        let xml = TestInputStrings.pageBreaks
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" lang="en-US" xml:lang="en-US">
              <head>
                <title>Chapter 1, Black Powder War</title>
                <meta charset="utf-8"/>
                <link href="../css/prh_resets.css" rel="stylesheet" type="text/css"/>
                <link href="../css/rh_static.css" rel="stylesheet" type="text/css"/>
                <link href="../css/9780345493439_style.css" rel="stylesheet" type="text/css"/>
                <meta content="urn:uuid:52698e83-e600-48be-b763-c64bde1e3e0c" name="Adept.expected.resource"/>
              </head>
              <body>
                <a id="d1-d2s6d3s2"/>
                <div class="page_top_padding">
                  <span epub:type="pagebreak" id="page_9" role="doc-pagebreak" title="9"/>
                  <h1 class="para-cn-chap-pg trajan-pro-3">
                    <span id="chapter_one-sentence0"><span id="chapter_one-word1"><span id="chapter_one-word0">CHAPTER </span>1</span></span>
                  </h1>
                  <div class="para-orn">
                    <span class="figure figure_dingbat"><img alt="" class="height_1em" role="presentation" src="../images/Novi_9780345493439_epub3_001_r1.jpg"/></span>
                  </div>
                  <p class="para-pf dropcaps3line char-dropcap-DC trajan-pro-3-dc" style="text-indent:0;">
                    <span id="chapter_one-sentence1"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2">The </span>hot </span>wind </span>blowing </span>into </span>Macao </span>was </span>sluggish </span>and </span>unrefreshing, </span>only </span>stirring </span>up </span>the </span>rotting </span>salt </span>smell </span>of </span>the </span>harbor, </span>the </span>fish-corpses </span>and </span>great </span>knots </span>of </span>black-red </span>seaweed, </span>the </span>effluvia </span>of </span>human </span>and </span>dragon </span>wastes. </span></span>
                    <span id="chapter_one-sentence2"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37">Even </span>so </span>the </span>sailors </span>were </span>sitting </span>crowded </span>along </span>the </span>rails </span>of </span>the </span><i class="char-i">Allegiance</i></span> for </span>a </span>breath </span>of </span>the </span>moving </span>air, </span>leaning </span>against </span>one </span>another </span>to </span>get </span>a </span>little </span>room. </span></span>
                    <span id="chapter_one-sentence3"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66">A </span>little </span>scuffling </span>broke </span>out </span>amongst </span>them </span>from </span>time </span>to </span>time, </span>a </span>dull </span>exchange </span>of </span>shoving </span>back </span>and </span>forth, </span>but </span>these </span>quarrels </span>died </span>almost </span>at </span>once </span>in </span>the </span>punishing </span>heat.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence4"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span id="chapter_one-word97"><span id="chapter_one-word96">Temeraire </span>lay </span>disconsolately </span>upon </span>the </span>dragondeck, </span>gazing </span>towards </span>the </span>white </span>haze </span>of </span>the </span>open </span>ocean, </span>the </span>aviators </span>on </span>duty </span>lying </span>half-asleep </span>in </span>his </span>great </span>shadow. </span></span>
                    <span id="chapter_one-sentence5"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121">Laurence </span>himself </span>had </span>sacrificed </span>dignity </span>so </span>far </span>as </span>to </span>take </span>off </span>his </span>coat, </span>as </span>he </span>was </span>sitting </span>in </span>the </span>crook </span>of </span>Temeraire’s </span>foreleg </span>and </span>so </span>concealed </span>from </span>view.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence6"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207"><span id="chapter_one-word206"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span id="chapter_one-word149">“I </span>am </span>sure </span>I </span>could </span>pull </span>the </span>ship </span>out </span>of </span>the </span>harbor,” </span>Temeraire </span>said, </span>not </span>for </span>the </span>first </span>time </span>in </span>the </span>past </span>week; </span>and </span>sighed </span>when </span>this </span>amiable </span>plan </span>was </span>again </span>refused: </span>in </span>a </span>calm </span>he </span>might </span>indeed </span>have </span>been </span>able </span>to </span>tow </span>even </span>the </span>enormous </span>dragon </span>transport, </span>but </span>against </span>a </span>direct </span>headwind </span>he </span>could </span>only </span>exhaust </span>himself </span>to </span>no </span>purpose.</span></span>
                  </p>
                  <span epub:type="pagebreak" id="page_10" role="doc-pagebreak" title="10"/>
                  <p class="para-p">
                    <span id="chapter_one-sentence7"><span id="chapter_one-word224"><span id="chapter_one-word223"><span id="chapter_one-word222"><span id="chapter_one-word221"><span id="chapter_one-word220"><span id="chapter_one-word219"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210">“Even </span>in </span>a </span>calm </span>you </span>could </span>scarcely </span>pull </span>her </span>any </span>great </span>distance,” </span>Laurence </span>added </span>consolingly. </span></span>
                    <span id="chapter_one-sentence8"><span id="chapter_one-word266"><span id="chapter_one-word265"><span id="chapter_one-word264"><span id="chapter_one-word263"><span id="chapter_one-word262"><span id="chapter_one-word261"><span id="chapter_one-word260"><span id="chapter_one-word259"><span id="chapter_one-word258"><span id="chapter_one-word257"><span id="chapter_one-word256"><span id="chapter_one-word255"><span id="chapter_one-word254"><span id="chapter_one-word253"><span id="chapter_one-word252"><span id="chapter_one-word251"><span id="chapter_one-word250"><span id="chapter_one-word249"><span id="chapter_one-word248"><span id="chapter_one-word247"><span id="chapter_one-word246"><span id="chapter_one-word245"><span id="chapter_one-word244"><span id="chapter_one-word243"><span id="chapter_one-word242"><span id="chapter_one-word241"><span id="chapter_one-word240"><span id="chapter_one-word239"><span id="chapter_one-word238"><span id="chapter_one-word237"><span id="chapter_one-word236"><span id="chapter_one-word235"><span id="chapter_one-word234"><span id="chapter_one-word233"><span id="chapter_one-word232"><span id="chapter_one-word231"><span id="chapter_one-word230"><span id="chapter_one-word229"><span id="chapter_one-word228"><span id="chapter_one-word227"><span id="chapter_one-word226"><span id="chapter_one-word225">“A </span>few </span>miles </span>may </span>be </span>of </span>some </span>use </span>out </span>in </span>the </span>open </span>ocean, </span>but </span>at </span>present </span>we </span>may </span>as </span>well </span>stay </span>in </span>harbor, </span>and </span>be </span>a </span>little </span>more </span>comfortable; </span>we </span>would </span>make </span>very </span>little </span>speed </span>even </span>if </span>we </span>could </span>get </span>her </span>out.”</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence9"><span id="chapter_one-word293"><span id="chapter_one-word292"><span id="chapter_one-word291"><span id="chapter_one-word290"><span id="chapter_one-word289"><span id="chapter_one-word288"><span id="chapter_one-word287"><span id="chapter_one-word286"><span id="chapter_one-word285"><span id="chapter_one-word284"><span id="chapter_one-word283"><span id="chapter_one-word282"><span id="chapter_one-word281"><span id="chapter_one-word280"><span id="chapter_one-word279"><span id="chapter_one-word278"><span id="chapter_one-word277"><span id="chapter_one-word276"><span id="chapter_one-word275"><span id="chapter_one-word274"><span id="chapter_one-word273"><span id="chapter_one-word272"><span id="chapter_one-word271"><span id="chapter_one-word270"><span id="chapter_one-word269"><span id="chapter_one-word268"><span id="chapter_one-word267">“It </span>seems </span>a </span>great </span>pity </span>to </span>me </span>that </span>we </span>must </span>always </span>be </span>waiting </span>on </span>the </span>wind, </span>when </span>everything </span>else </span>is </span>ready </span>and </span>we </span>are </span>also,” </span>Temeraire </span>said. </span></span>
                    <span id="chapter_one-sentence10"><span id="chapter_one-word309"><span id="chapter_one-word308"><span id="chapter_one-word307"><span id="chapter_one-word306"><span id="chapter_one-word305"><span id="chapter_one-word304"><span id="chapter_one-word303"><span id="chapter_one-word302"><span id="chapter_one-word301"><span id="chapter_one-word300"><span id="chapter_one-word299"><span id="chapter_one-word298"><span id="chapter_one-word297"><span id="chapter_one-word296"><span id="chapter_one-word295"><span id="chapter_one-word294">“I </span>would </span>so </span>like </span>to </span>be </span>home </span><i class="char-i">soon:</i></span> there </span>is </span>so </span>very </span>much </span>to </span>be </span>done.” </span></span>
                    <span id="chapter_one-sentence11"><span id="chapter_one-word318"><span id="chapter_one-word317"><span id="chapter_one-word316"><span id="chapter_one-word315"><span id="chapter_one-word314"><span id="chapter_one-word313"><span id="chapter_one-word312"><span id="chapter_one-word311"><span id="chapter_one-word310">His </span>tail </span>thumped </span>hollowly </span>upon </span>the </span>boards, </span>for </span>emphasis.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence12"><span id="chapter_one-word354"><span id="chapter_one-word353"><span id="chapter_one-word352"><span id="chapter_one-word351"><span id="chapter_one-word350"><span id="chapter_one-word349"><span id="chapter_one-word348"><span id="chapter_one-word347"><span id="chapter_one-word346"><span id="chapter_one-word345"><span id="chapter_one-word344"><span id="chapter_one-word343"><span id="chapter_one-word342"><span id="chapter_one-word341"><span id="chapter_one-word340"><span id="chapter_one-word339"><span id="chapter_one-word338"><span id="chapter_one-word337"><span id="chapter_one-word336"><span id="chapter_one-word335"><span id="chapter_one-word334"><span id="chapter_one-word333"><span id="chapter_one-word332"><span id="chapter_one-word331"><span id="chapter_one-word330"><span id="chapter_one-word329"><span id="chapter_one-word328"><span id="chapter_one-word327"><span id="chapter_one-word326"><span id="chapter_one-word325"><span id="chapter_one-word324"><span id="chapter_one-word323"><span id="chapter_one-word322"><span id="chapter_one-word321"><span id="chapter_one-word320"><span id="chapter_one-word319">“I </span>beg </span>you </span>will </span>not </span>raise </span>your </span>hopes </span>too </span>high,” </span>Laurence </span>said, </span>himself </span>a </span>little </span>hopelessly: </span>urging </span>Temeraire </span>to </span>restraint </span>had </span>so </span>far </span>not </span>produced </span>any </span>effect, </span>and </span>he </span>did </span>not </span>expect </span>a </span>different </span>event </span>now. </span></span>
                    <span id="chapter_one-sentence13"><span id="chapter_one-word368"><span id="chapter_one-word367"><span id="chapter_one-word366"><span id="chapter_one-word365"><span id="chapter_one-word364"><span id="chapter_one-word363"><span id="chapter_one-word362"><span id="chapter_one-word361"><span id="chapter_one-word360"><span id="chapter_one-word359"><span id="chapter_one-word358"><span id="chapter_one-word357"><span id="chapter_one-word356"><span id="chapter_one-word355">“You </span>must </span>be </span>prepared </span>to </span>endure </span>some </span>delays; </span>at </span>home </span>as </span>much </span>as </span>here.”</span></span>
                  </p>
                </div>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedDup2() throws {
        let xml = TestInputStrings.dup2
        /*
        let xml = """
                <div class="fmtx"><span id="kobo.85.1" class="calibre3">An unpleasantness was a cart rumbling through the street below one’s bedroom too early in the morning.</span><span id="kobo.85.2" class="calibre3"> It was water in one’s boots on winter roads, a chest cough on a cold day, a bitter wind finding a chink in walls; it was sour wine, stringy meat, a tedious sermon in chapel, a ceremony running long in summer heat.</span></div>
                <div class="fmtx"><span id="kobo.86.1" class="calibre3">Unpleasantness was not the plague and burying children, it was not Sarantine Fire, not the Day of the Dead, or the <i class="calibre7">zubir</i> of the Aldwood appearing out of fog with blood dripping from its horns, it was not .</span><span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span><span id="kobo.86.4" class="calibre3"> this.</span><span id="kobo.86.5" class="calibre3"> It was not this.</span></div>
                """
         */

        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <div class="fmtx">
                  <span id="chapter_one-sentence0"><span id="kobo.85.1" class="calibre3"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">An </span>unpleasantness </span>was </span>a </span>cart </span>rumbling </span>through </span>the </span>street </span>below </span>one’s </span>bedroom </span>too </span>early </span>in </span>the </span>morning.</span></span></span>
                  <span id="chapter_one-sentence1"><span id="kobo.85.2" class="calibre3"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">It </span>was </span>water </span>in </span>one’s </span>boots </span>on </span>winter </span>roads, </span>a </span>chest </span>cough </span>on </span>a </span>cold </span>day, </span>a </span>bitter </span>wind </span>finding </span>a </span>chink </span>in </span>walls; </span>it </span>was </span>sour </span>wine, </span>stringy </span>meat, </span>a </span>tedious </span>sermon </span>in </span>chapel, </span>a </span>ceremony </span>running </span>long </span>in </span>summer </span>heat.</span></span></span>
                </div>
                <div class="fmtx">
                  <span id="chapter_one-sentence2"><span id="chapter_one-word97"><span id="kobo.86.1" class="calibre3"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59">Unpleasantness </span>was </span>not </span>the </span>plague </span>and </span>burying </span>children, </span>it </span>was </span>not </span>Sarantine </span>Fire, </span>not </span>the </span>Day </span>of </span>the </span>Dead, </span>or </span>the </span><i class="calibre7">zubir</i></span> of </span>the </span>Aldwood </span>appearing </span>out </span>of </span>fog </span>with </span>blood </span>dripping </span>from </span>its </span>horns, </span>it </span>was </span>not .<span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span></span></span> <span id="kobo.86.4" class="calibre3">this.</span></span></span>
                  <span id="chapter_one-sentence3"><span id="kobo.86.5" class="calibre3"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98">It </span>was </span>not </span>this.</span></span></span>
                </div>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testDeepNesting() throws {
        let xml = """
                    <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.235.1">The moment the man riding for Giraffe goes to change hands, when his control and attention are claimed for a heartbeat or two as he needs to glance down, take his eyes off her, Adria moves Sauradia </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.236.1">hard</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.1"> back to the right—reins and knees and voice and leaning far over that way—and her grey does exactly what she’s trained him to do, riding for two weeks here, twice a day, every day. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.2">He switches his lead—beautifully, for her—and </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.238.1">goes by the big man’s horse</span></span> <span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.239.1">on the inside</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.240.1">.</span></p>
                        <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.241.1">She hears a colossal roar as she passes, and because this is about joy and anger, both, because it might be the last time she is in the world like this, free to be what she wants to be, and because the Tower rider is still just behind, she swings her club hard, with her left hand, at the big man just as he is turning back towards her, too late, his own weapon in the wrong hand, and she cracks him on the near forearm, so that he cries out in pain (bones are broken, she knows it) and lets fall his reins and . . .</span></p>
                        <p class="x04-Body-Text"><span id="page_173" epub:type="pagebreak" title="173"/><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.1">It almost works. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.2">His horse skitters awkwardly as she passes him. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.3">The oncoming Tower horse could easily have bumped it, or stumbled avoiding it. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.4">But the rider for Tower, that hard southerner who has won here many times, really is good, and he’s been watching, has seen her cut back to the right, and so he is ready, he isn’t too close, and he takes his horse wider left, and past, as well.</span></p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.1"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.235.1"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">The </span>moment </span>the </span>man </span>riding </span>for </span>Giraffe </span>goes </span>to </span>change </span>hands, </span>when </span>his </span>control </span>and </span>attention </span>are </span>claimed </span>for </span>a </span>heartbeat </span>or </span>two </span>as </span>he </span>needs </span>to </span>glance </span>down, </span>take </span>his </span>eyes </span>off </span>her, </span>Adria </span>moves </span>Sauradia </span></span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.236.1">hard</span></span></span> back </span>to </span>the </span>right—</span>reins </span>and </span>knees </span>and </span>voice </span>and </span>leaning </span>far </span>over </span>that </span>way—</span>and </span>her </span>grey </span>does </span>exactly </span>what </span>she’s </span>trained </span>him </span>to </span>do, </span>riding </span>for </span>two </span>weeks </span>here, </span>twice </span>a </span>day, </span>every </span>day. </span></span></span>
                  <span id="chapter_one-sentence1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.239.1"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.238.1"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.2"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74">He </span>switches </span>his </span>lead—</span>beautifully, </span>for </span>her—</span>and </span></span><span class="i">goes </span></span><span class="i">by </span></span><span class="i">the </span></span><span class="i">big </span></span><span class="i">man’s </span></span><span class="i">horse</span></span></span> <span class="i">on </span></span><span class="i">the </span></span><span class="i">inside</span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.240.1">.</span></span></span></span>
                </p>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence2"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.241.1"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span id="chapter_one-word149"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91">She </span>hears </span>a </span>colossal </span>roar </span>as </span>she </span>passes, </span>and </span>because </span>this </span>is </span>about </span>joy </span>and </span>anger, </span>both, </span>because </span>it </span>might </span>be </span>the </span>last </span>time </span>she </span>is </span>in </span>the </span>world </span>like </span>this, </span>free </span>to </span>be </span>what </span>she </span>wants </span>to </span>be, </span>and </span>because </span>the </span>Tower </span>rider </span>is </span>still </span>just </span>behind, </span>she </span>swings </span>her </span>club </span>hard, </span>with </span>her </span>left </span>hand, </span>at </span>the </span>big </span>man </span>just </span>as </span>he </span>is </span>turning </span>back </span>towards </span>her, </span>too </span>late, </span>his </span>own </span>weapon </span>in </span>the </span>wrong </span>hand, </span>and </span>she </span>cracks </span>him </span>on </span>the </span>near </span>forearm, </span>so </span>that </span>he </span>cries </span>out </span>in </span>pain </span>(bones </span>are </span>broken, </span>she </span>knows </span>it) </span>and </span>lets </span>fall </span>his </span>reins </span>and . . .</span></span></span>
                </p>
                <p class="x04-Body-Text">
                  <span id="page_173" epub:type="pagebreak" title="173"/>
                  <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.1"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196">It </span>almost </span>works. </span></span></span>
                  <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.2"><span id="chapter_one-word206"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199">His </span>horse </span>skitters </span>awkwardly </span>as </span>she </span>passes </span>him. </span></span></span>
                  <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.3"><span id="chapter_one-word219"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207">The </span>oncoming </span>Tower </span>horse </span>could </span>easily </span>have </span>bumped </span>it, </span>or </span>stumbled </span>avoiding </span>it. </span></span></span>
                  <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.4"><span id="chapter_one-word268"><span id="chapter_one-word267"><span id="chapter_one-word266"><span id="chapter_one-word265"><span id="chapter_one-word264"><span id="chapter_one-word263"><span id="chapter_one-word262"><span id="chapter_one-word261"><span id="chapter_one-word260"><span id="chapter_one-word259"><span id="chapter_one-word258"><span id="chapter_one-word257"><span id="chapter_one-word256"><span id="chapter_one-word255"><span id="chapter_one-word254"><span id="chapter_one-word253"><span id="chapter_one-word252"><span id="chapter_one-word251"><span id="chapter_one-word250"><span id="chapter_one-word249"><span id="chapter_one-word248"><span id="chapter_one-word247"><span id="chapter_one-word246"><span id="chapter_one-word245"><span id="chapter_one-word244"><span id="chapter_one-word243"><span id="chapter_one-word242"><span id="chapter_one-word241"><span id="chapter_one-word240"><span id="chapter_one-word239"><span id="chapter_one-word238"><span id="chapter_one-word237"><span id="chapter_one-word236"><span id="chapter_one-word235"><span id="chapter_one-word234"><span id="chapter_one-word233"><span id="chapter_one-word232"><span id="chapter_one-word231"><span id="chapter_one-word230"><span id="chapter_one-word229"><span id="chapter_one-word228"><span id="chapter_one-word227"><span id="chapter_one-word226"><span id="chapter_one-word225"><span id="chapter_one-word224"><span id="chapter_one-word223"><span id="chapter_one-word222"><span id="chapter_one-word221"><span id="chapter_one-word220">But </span>the </span>rider </span>for </span>Tower, </span>that </span>hard </span>southerner </span>who </span>has </span>won </span>here </span>many </span>times, </span>really </span>is </span>good, </span>and </span>he’s </span>been </span>watching, </span>has </span>seen </span>her </span>cut </span>back </span>to </span>the </span>right, </span>and </span>so </span>he </span>is </span>ready, </span>he </span>isn’t </span>too </span>close, </span>and </span>he </span>takes </span>his </span>horse </span>wider </span>left, </span>and </span>past, </span>as </span>well.</span></span></span>
                </p>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedMovedWord() throws {
        let xml = """
             <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">Only after he’d made his wager, three serales and twenty doppani on the Falcon district to win, did he consider that Aunt Mina hadn’t said the horse would </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">win</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1">, only told him to bet on it.</span></p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Only </span>after </span>he’d </span>made </span>his </span>wager, </span>three </span>serales </span>and </span>twenty </span>doppani </span>on </span>the </span>Falcon </span>district </span>to </span>win, </span>did </span>he </span>consider </span>that </span>Aunt </span>Mina </span>hadn’t </span>said </span>the </span>horse </span>would </span></span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">win</span></span>, </span>only </span>told </span>him </span>to </span>bet </span>on </span>it.</span></span></span>
                </p>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedDupIds3() throws {
        //let xml = """
          //  <p>So she sat on, with closed eyes, and half believed herself in Wonderland, though she knew she had but to open them again, and all would change to dull reality⁠—the grass would be only rustling in the wind, and the pool rippling to the waving of the reeds⁠—the rattling teacups would change to tinkling sheep-bells, and the Queen’s shrill cries to the voice of the shepherd boy⁠—and the sneeze of the baby, the shriek of the Gryphon, and all the other queer noises, would change (she knew) to the confused clamour of the busy farmyard⁠—while the lowing of the cattle in the distance would take the place of the Mock Turtle’s heavy sobs.</p>
           // """
        
        let xml = """
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old, Father William,” the young man said,</span>
                            <br/>
                            <span class="i1">“And your hair has become very white;</span>
                            <br/>
                            <span>And yet you incessantly stand on your head⁠—</span>
                            <br/>
                            <span class="i1">Do you think, at your age, it is right?”</span>
                        </p>
                    </blockquote>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <blockquote epub:type="z3998:poem">
                  <p>
                    <span id="chapter_one-sentence0"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0"><span>“You </span></span><span>are </span></span><span>old, </span></span><span>Father </span></span><span>William,” </span></span><span>the </span></span><span>young </span></span><span>man </span></span><span>said,</span> <br/></span><span class="i1">“And </span></span><span class="i1">your </span></span><span class="i1">hair </span></span><span class="i1">has </span></span><span class="i1">become </span></span><span class="i1">very </span></span><span class="i1">white;</span> <br/></span><span>And </span></span><span>yet </span></span><span>you </span></span><span>incessantly </span></span><span>stand </span></span><span>on </span></span><span>your </span></span><span>head⁠—</span> <br/></span><span class="i1">Do </span></span><span class="i1">you </span></span><span class="i1">think, </span></span><span class="i1">at </span></span><span class="i1">your </span></span><span class="i1">age, </span></span><span class="i1">it </span></span><span class="i1">is </span></span><span class="i1">right?”</span></span></span>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedSong() throws {
        let xml = """
                        <blockquote epub:type="z3998:song">
                            <p>
                                <span>“ ‘Will you walk a little faster?’ said a whiting to a snail.</span>
                                <br/>
                                <span>‘There’s a porpoise close behind us, and he’s treading on my tail.</span>
                            </p>
                            <p>
                                <span>See how eagerly the lobsters and the turtles all advance!</span>
                                <br/>
                                <span>They are waiting on the shingle⁠—will you come and join the dance?</span>
                            </p>
                            <p>
                                <span>Will you, won’t you, will you, won’t you, will you join the dance?</span>
                                <br/>
                                <span>Will you, won’t you, will you, won’t you, won’t you join the dance?</span>
                            </p>
                            <p>
                                <span>You can really have no notion how delightful it will be,</span>
                                <br/>
                                <span>When they take us up and throw us, with the lobsters, out to sea!’</span>
                                <br/>
                                <span>But the snail replied ‘Too far, too far!’ and gave a look askance⁠—</span>
                                <br/>
                                <span>Said he thanked the whiting kindly, but he would not join the dance.</span>
                            </p>
                            <p>
                                <span>Would not, could not, would not, could not, would not join the dance.</span>
                                <br/>
                                <span>Would not, could not, would not, could not, could not join the dance.</span>
                            </p>
                            <p>
                                <span>‘What matters it how far we go?’ his scaly friend replied.</span>
                                <br/>
                                <span>‘There is another shore, you know, upon the other side.</span>
                                <br/>
                                <span>The further off from England the nearer is to France⁠—</span>
                                <br/>
                                <span>Then turn not pale, beloved snail, but come and join the dance.</span>
                            </p>
                            <p>
                                <span>Will you, won’t you, will you, won’t you, will you join the dance?</span>
                                <br/>
                                <span>Will you, won’t you, will you, won’t you, won’t you join the dance?’ ”</span>
                            </p>
                        </blockquote>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <blockquote epub:type="z3998:song">
                  <p>
                    <span id="chapter_one-sentence0"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0"><span>“ ‘Will </span></span><span>you </span></span><span>walk </span></span><span>a </span></span><span>little </span></span><span>faster?’ </span></span></span>
                    <span id="chapter_one-sentence1"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span>said </span></span><span>a </span></span><span>whiting </span></span><span>to </span></span><span>a </span></span><span>snail.</span> <br/></span></span>
                    <span id="chapter_one-sentence2"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span>‘There’s </span></span><span>a </span></span><span>porpoise </span></span><span>close </span></span><span>behind </span></span><span>us, </span></span><span>and </span></span><span>he’s </span></span><span>treading </span></span><span>on </span></span><span>my </span></span><span>tail.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence3"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span>See </span></span><span>how </span></span><span>eagerly </span></span><span>the </span></span><span>lobsters </span></span><span>and </span></span><span>the </span></span><span>turtles </span></span><span>all </span></span><span>advance!</span> <br/></span></span>
                    <span id="chapter_one-sentence4"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span>They </span></span><span>are </span></span><span>waiting </span></span><span>on </span></span><span>the </span></span><span>shingle⁠—</span></span><span>will </span></span><span>you </span></span><span>come </span></span><span>and </span></span><span>join </span></span><span>the </span></span><span>dance?</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence5"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span> <br/></span></span>
                    <span id="chapter_one-sentence6"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>won’t </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence7"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span>You </span></span><span>can </span></span><span>really </span></span><span>have </span></span><span>no </span></span><span>notion </span></span><span>how </span></span><span>delightful </span></span><span>it </span></span><span>will </span></span><span>be,</span> <br/></span><span>When </span></span><span>they </span></span><span>take </span></span><span>us </span></span><span>up </span></span><span>and </span></span><span>throw </span></span><span>us, </span></span><span>with </span></span><span>the </span></span><span>lobsters, </span></span><span>out </span></span><span>to </span></span><span>sea!’</span> <br/></span></span>
                    <span id="chapter_one-sentence8"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span>But </span></span><span>the </span></span><span>snail </span></span><span>replied </span></span><span>‘Too </span></span><span>far, </span></span><span>too </span></span><span>far!’ </span></span></span>
                    <span id="chapter_one-sentence9"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span>and </span></span><span>gave </span></span><span>a </span></span><span>look </span></span><span>askance⁠—</span> <br/></span><span>Said </span></span><span>he </span></span><span>thanked </span></span><span>the </span></span><span>whiting </span></span><span>kindly, </span></span><span>but </span></span><span>he </span></span><span>would </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence10"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span>Would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span> <br/></span></span>
                    <span id="chapter_one-sentence11"><span id="chapter_one-word149"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span>Would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>could </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence12"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span>‘What </span></span><span>matters </span></span><span>it </span></span><span>how </span></span><span>far </span></span><span>we </span></span><span>go?’ </span></span></span>
                    <span id="chapter_one-sentence13"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span>his </span></span><span>scaly </span></span><span>friend </span></span><span>replied.</span> <br/></span></span>
                    <span id="chapter_one-sentence14"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span>‘There </span></span><span>is </span></span><span>another </span></span><span>shore, </span></span><span>you </span></span><span>know, </span></span><span>upon </span></span><span>the </span></span><span>other </span></span><span>side.</span> <br/></span></span>
                    <span id="chapter_one-sentence15"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span>The </span></span><span>further </span></span><span>off </span></span><span>from </span></span><span>England </span></span><span>the </span></span><span>nearer </span></span><span>is </span></span><span>to </span></span><span>France⁠—</span> <br/></span><span>Then </span></span><span>turn </span></span><span>not </span></span><span>pale, </span></span><span>beloved </span></span><span>snail, </span></span><span>but </span></span><span>come </span></span><span>and </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence16"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span> <br/></span></span>
                    <span id="chapter_one-sentence17"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207"><span id="chapter_one-word206"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>won’t </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?’ ”</span></span></span>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testImgAlt() throws {
        let xml = """
             <p>“Repeat, <q>‘<i>you are old, Father William,</i>’</q>” said the Caterpillar.</p>
             <figure id="illustration-16">
                <img alt="A young man in rural costume stares at an old fat man who is standing on his head." src="../images/illustration-16.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
             </figure>
             <blockquote epub:type="z3998:poem">
               <p>
                 <span>“You are old, Father William,” the young man said,</span>
                 <br/>
               </p>
             </blockquote>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">“Repeat, </span><q>‘<i>you </i></q></span><q><i>are </i></q></span><q><i>old, </i></q></span><q><i>Father </i></q></span><q><i>William,</i>’</q>” </span>said </span>the </span>Caterpillar.</span></span>
                </p>
                <figure id="illustration-16">
                  <img alt="A young man in rural costume stares at an old fat man who is standing on his head." src="../images/illustration-16.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
                </figure>
                <blockquote epub:type="z3998:poem">
                  <p>
                    <span id="chapter_one-sentence1"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span>“You </span></span><span>are </span></span><span>old, </span></span><span>Father </span></span><span>William,” </span></span><span>the </span></span><span>young </span></span><span>man </span></span><span>said,</span></span></span>
                    <br/>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }

    
    func assertNestedTags( xml:String, expected:String ) throws {
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let words = sentences.flatMap { Tokenizer().tokenizeWords(text: $0) }
        let result = try tagger.tagAndNest(words: words, sentences: sentences, chapterId: "chapter_one", doc: doc)

        XCTAssert(result == expected)
    }
}

