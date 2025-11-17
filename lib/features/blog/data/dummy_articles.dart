// lib/features/blog/data/dummy_articles.dart
import 'package:final_project/models/blog_articles.dart';

// THAY THẾ NỘI DUNG PLACEHOLDER:
const String _loremIpsumParagraph = """
Việc khám phá một vùng đất mới không chỉ dừng lại ở việc ngắm nhìn cảnh đẹp. Đó là hành trình đắm mình vào văn hóa, cảm nhận nhịp sống và lắng nghe những câu chuyện thầm lặng mà chỉ người bản địa mới có thể kể. Mỗi chuyến đi là một cơ hội để học hỏi, để mở mang tầm mắt và để tìm thấy một phần mới của chính mình. Từ những con hẻm nhỏ ồn ào đến những ngọn núi hùng vĩ, mỗi nơi đều ẩn chứa một vẻ đẹp riêng, một bài học riêng.

Du lịch, trên hết, là hành trình đi tìm sự kết nối. Kết nối với thiên nhiên, kết nối với con người, và quan trọng nhất, kết nối với chính bản thân mình. Đó là lý do tại sao chúng tôi tin vào những trải nghiệm chân thực, những tour 'vetted' (thẩm định) kỹ càng, nơi bạn không chỉ là một du khách, mà là một người trải nghiệm.
""";

const String _loremIpsumShort = "Bởi lẽ, du lịch không phải là để chạy trốn cuộc sống, mà là để cuộc sống không chạy mất khỏi chúng ta.";

final List<BlogArticle> DUMMY_ARTICLES = [
  // Bài 1
  BlogArticle(
    id: 'bai-viet-1',
    title: 'Gặp gỡ Trưởng Bản Sàng: Tour Trải nghiệm Cà phê',
    excerpt: 'Đằng sau mỗi tách cà phê là cả một câu chuyện về văn hóa. Cùng GoLoca tìm hiểu quy trình thẩm định 5 bước và gặp gỡ Trưởng bản Sàng.',
    content: """
# Câu chuyện đằng sau hạt cà phê

Chúng tôi tìm đến Sàng, một trưởng bản người H'Mông, vào một buổi chiều sương mù. Không khí đặc quánh mùi cà phê rang. Anh Sàng, với nụ cười hiền hậu, đã chia sẻ về cách mà hạt cà phê không chỉ là sinh kế, mà còn là di sản văn hóa mà cha ông để lại. "Chúng tôi không trồng cà phê," anh nói, "chúng tôi sống cùng cà phê."

## Quy trình 5 bước "GoLoca Vetted"

Để mang đến cho bạn trải nghiệm chân thực này, GoLoca đã áp dụng quy trình thẩm định 5 bước nghiêm ngặt:

1.  **Bước 1: Chứng thực bản địa:** Đảm bảo tour được vận hành bởi người dân địa phương, mang lại lợi ích trực tiếp cho cộng đồng.
2.  **Bước 2: Trải nghiệm thực tế:** Đội ngũ GoLoca tham gia tour ẩn danh, đánh giá mọi khía cạnh từ an toàn, vệ sinh đến chiều sâu nội dung.
3.  **Bước 3: Đánh giá tác động bền vững:** Phân tích tác động của tour lên môi trường và văn hóa địa phương.
4.  **Bước 4: Phỏng vấn cộng đồng:** Lắng nghe ý kiến từ những người dân xung quanh, không chỉ những người tham gia trực tiếp.
5.  **Bước 5: Phê duyệt & Lên kệ:** Chỉ những tour vượt qua 4 bước trên mới được gắn mác "GoLoca Vetted".

![Ảnh minh họa](https://picsum.photos/id/1060/800/400)

*Trưởng bản Sàng bên vườn cà phê của mình.*

Hành trình này không chỉ là về việc nếm thử cà phê, mà là về việc hiểu được sự kiên nhẫn, sự chắt chiu của người nông dân, và cảm nhận được linh hồn của núi rừng trong từng giọt đắng.

$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/1060/600/400',
    authorName: 'GoLoca Editor',
    createdAt: DateTime(2025, 11, 10),
    tags: ['cà phê', 'bản địa', 'thẩm định'],
  ),
  // Bài 2
  BlogArticle(
    id: 'bai-viet-2',
    title: 'Tour Trekking Tà Xùa: 5 Ngày Cắm Trại & Săn Mây',
    excerpt: 'Biển mây Tà Xùa là phần thưởng, nhưng hành trình chinh phục nó còn giá trị hơn. Đội ngũ GoLoca đã thử nghiệm cung đường 30km, và đây là ghi chép của chúng tôi.',
    content: """
# Hành trình săn mây Tà Xùa

Đối với nhiều người, Tà Xùa là một giấc mơ. Đối với chúng tôi, đó là một thử thách. 5 ngày, 30km đường rừng, và vô số con dốc "thở không ra hơi".

## Ngày 1: Xuất phát
Chúng tôi bắt đầu từ Hà Nội, lòng đầy háo hức. Cung đường lên Tà Xùa không dễ dàng, nhưng cảnh vật hai bên đường đã xua đi mệt mỏi. $_loremIpsumShort

## Ngày 2: Lên đỉnh "Sống Lưng Khủng Long"
Sương mù dày đặc. Tầm nhìn chỉ vài mét. Chính lúc này, tinh thần đồng đội được đẩy lên cao nhất. Chúng tôi đã lên tới đỉnh khi mặt trời vừa lặn. Cảm giác thật khó tả.

![Ảnh mây](https://picsum.photos/id/1043/800/400)

Việc trekking đòi hỏi sự chuẩn bị kỹ lưỡng về thể lực và dụng cụ. Đừng bao giờ chủ quan với núi rừng.

$_loremIpsumParagraph

### Bạn cần chuẩn bị gì?
* Giày trekking chuyên dụng (đế bám tốt)
* Áo khoác 3 lớp (giữ ấm, chống gió, chống nước)
* Đồ ăn nhẹ (thanh năng lượng, sô cô la)
* Gậy trekking (trợ lực cực kỳ quan trọng)
* Và một ý chí thép.

$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/1043/600/400',
    authorName: 'Quỳnh Đặng',
    createdAt: DateTime(2025, 11, 5),
    tags: ['trekking', 'tà xùa', 'săn mây'],
  ),
  // Bài 3
  BlogArticle(
    id: 'bai-viet-3',
    title: 'Nghệ thuật làm gốm Bát Tràng: Không chỉ là đất',
    excerpt: 'Hàng thế kỷ, những đôi bàn tay khéo léo ở Bát Tràng đã biến đất vô tri thành tuyệt tác. Cùng GoLoca trò chuyện với nghệ nhân 70 năm tuổi nghề.',
    content: """
# Đất và Hồn

Gốm Bát Tràng không chỉ là một sản phẩm thương mại. Đó là văn hóa. Đó là lịch sử. Đó là "cái hồn" của người thợ được gửi gắm qua từng nét men, từng hoa văn.

![Ảnh gốm](https://picsum.photos/id/1071/800/400)

Chúng tôi đến Bát Tràng vào một ngày cuối thu. Không khí se lạnh làm nổi bật hơi ấm từ những lò nung.

$_loremIpsumParagraph

## Trò chuyện cùng nghệ nhân
Chúng tôi đã có cơ hội trò chuyện cùng nghệ nhân Phạm Văn An. Ông chia sẻ: "Làm gốm, cái khó nhất không phải là kỹ thuật, mà là giữ cho cái 'tâm' mình tĩnh. Đất cũng như người, có cảm xúc. Mình vội, nó vỡ. Mình nóng, nó nứt."

Những lời chia sẻ mộc mạc ấy giúp chúng tôi hiểu rằng, để làm ra một tác phẩm, người thợ gốm không chỉ dùng tay, mà còn dùng cả trái tim.

$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/1071/600/400',
    authorName: 'GoLoca Editor',
    createdAt: DateTime(2025, 10, 28),
    tags: ['làng nghề', 'bát tràng', 'nghệ nhân'],
  ),
  // Bài 4
  BlogArticle(
    id: 'bai-viet-4',
    title: 'Bí kíp du lịch bền vững: 5 cách để trở thành du khách có ý thức',
    excerpt: 'Du lịch không chỉ là khám phá, mà còn là trách nhiệm. GoLoca chia sẻ 5 bí kíp đơn giản để bảo vệ môi trường và văn hóa bản địa.',
    content: """
# Du lịch có ý thức: Khi "lấy đi" chỉ là những bức ảnh

Du lịch bền vững không phải là một khái niệm xa xôi. Đó là tổng hòa của những hành động nhỏ, bắt đầu từ chính ý thức của mỗi du khách.

1.  **Không "check-in" bằng rác:** Mang rác của bạn về, đặc biệt là rác thải nhựa. $_loremIpsumShort
2.  **Tôn trọng văn hóa:** Ăn mặc phù hợp, tìm hiểu phong tục địa phương trước khi đến. Một nụ cười và câu "cảm ơn" bằng tiếng bản địa luôn là cầu nối tốt nhất.
3.  **Chi tiêu thông minh:** Ưu tiên mua hàng thủ công địa phương, ăn ở các quán ăn của người dân, sử dụng hướng dẫn viên bản địa để lợi ích kinh tế ở lại với cộng đồng.
4.  **Tiết kiệm tài nguyên:** Tắt điện, nước khi không sử dụng tại nơi lưu trú. Tài nguyên ở những nơi xa xôi thường quý giá hơn bạn nghĩ.
5.  **Nói không với nhựa một lần:** Luôn mang theo bình nước cá nhân, ống hút tái sử dụng.

![Bãi biển](https://picsum.photos/id/129/800/400)

Mỗi hành động nhỏ của bạn đều góp phần bảo tồn vẻ đẹp mà bạn đang chiêm ngưỡng, cho cả những thế hệ sau.

$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/129/600/400',
    authorName: 'GoLoca Editor',
    createdAt: DateTime(2025, 10, 20),
    tags: ['bền vững', 'mẹo du lịch', 'trách nhiệm'],
  ),
  // Bài 5
  BlogArticle(
    id: 'bai-viet-5',
    title: 'Ẩm thực Hà Giang: Thắng cố và những món ăn bạn "chưa dám" thử',
    excerpt: 'Hà Giang không chỉ có hoa tam giác mạch. Ẩm thực nơi đây là một thử thách thú vị cho những "chiếc bụng dũng cảm". Bạn dám thử thắng cố, mèn mén hay rêu đá?',
    content: """
# Đặc sản Hà Giang: Thử thách của vị giác

Đến Hà Giang, nếu bạn chỉ tìm phở hay cơm, bạn đã bỏ lỡ 90% trải nghiệm. Nơi đây là thiên đường của những món ăn "kỳ lạ" nhưng lại là tinh túy của văn hóa vùng cao.

### Thắng cố
Món ăn biểu tượng. Một nồi lớn nấu từ nội tạng và thịt ngựa (hoặc bò), thêm các loại thảo mộc đặc trưng của núi rừng. Mùi có thể hơi nồng, nhưng khi ăn kèm mèn mén và chút rượu ngô, đó là một trải nghiệm "bùng nổ".

### Mèn mén
Cơm ngô. Ngô được xay, đồ hai lần, tơi xốp và thơm lừng. Đây là lương thực chính của người Mông.

### Rêu đá
Thường chỉ xuất hiện vào mùa mưa, rêu được lấy từ suối, làm sạch, và nấu canh hoặc nướng. Một món ăn thanh mát, mang đậm vị của tự nhiên.

![Ẩm thực](https://picsum.photos/id/225/800/400)

Ẩm thực Hà Giang không dành cho tất cả mọi người, nhưng nó chắc chắn dành cho những ai tìm kiếm sự nguyên bản.

$_loremIpsumParagraph
$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/225/600/400',
    authorName: 'Quỳnh Đặng',
    createdAt: DateTime(2025, 10, 15),
    tags: ['ẩm thực', 'hà giang', 'trải nghiệm'],
  ),
  // Bài 6
  BlogArticle(
    id: 'bai-viet-6',
    title: 'Quy trình thẩm định 5 bước của GoLoca hoạt động như thế nào?',
    excerpt: 'Làm thế nào một tour được gắn mác "GoLoca Vetted"? Chúng tôi minh bạch toàn bộ quy trình từ A-Z, từ kiểm tra pháp lý đến trải nghiệm thực tế.',
    content: """
# Quy trình Thẩm định (GoLoca Vetted)

Đây là giá trị cốt lõi và là lời cam kết của chúng tôi. "GoLoca Vetted" không phải là một nhãn dán cho vui. Đó là một quy trình kiểm soát chất lượng nghiêm ngặt để đảm bảo mọi trải nghiệm bạn đặt qua GoLoca đều an toàn, chân thực và bền vững.

![Tin cậy](https://picsum.photos/id/23/800/400)

**1. Kiểm tra pháp lý & Năng lực:** Chúng tôi xác minh đối tác có đầy đủ giấy phép, không vi phạm các quy tắc về lao động hay môi trường.
**2. Thẩm định trải nghiệm (ẩn danh):** Đội ngũ chuyên gia của GoLoca sẽ tham gia tour như một du khách bình thường để đánh giá khách quan nhất. "Chúng tôi ăn gì, ngủ ở đâu, thì khách hàng cũng sẽ như vậy."
**3. Đánh giá tác động bền vững:** Tour có mang lại lợi ích cho cộng đồng không? Có gây hại cho môi trường không? Chúng tôi ưu tiên các đối tác sử dụng tài nguyên địa phương.
**4. Phân tích an toàn:** Kiểm tra trang thiết bị (ví dụ: áo phao, xe cộ), phương án dự phòng, và các kịch bản xử lý khủng hoảng.
**5. Phê duyệt và giám sát liên tục:** Sau khi lên kệ, chúng tôi vẫn tiếp tục giám sát chất lượng qua phản hồi của khách hàng. Bất kỳ khiếu nại nào về an toàn đều được xử lý ngay lập tức.

$_loremIpsumParagraph
$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/23/600/400',
    authorName: 'GoLoca Editor',
    createdAt: DateTime(2025, 10, 10),
    tags: ['thẩm định', 'tin cậy', 'quy trình'],
  ),
  // Bài 7
  BlogArticle(
    id: 'bai-viet-7',
    title: 'Checklist trekking: Cần chuẩn bị gì cho chuyến đi Tà Xùa?',
    excerpt: 'Đừng để chuyến đi săn mây bị gián đoạn vì thiếu chuẩn bị. Đây là checklist đầy đủ từ giày, áo, thuốc men đến các vật dụng kỹ thuật số. Lưu lại ngay!',
    content: """
# Checklist Vàng cho Chuyến Trekking Tà Xùa

Một chuyến đi thành công bắt đầu từ sự chuẩn bị chu đáo. Thiếu một món đồ nhỏ có thể ảnh hưởng đến cả hành trình. Dưới đây là danh sách không thể thiếu:

### Trang phục (Ưu tiên: Nhẹ & Nhanh khô)
* **Giày trekking chuyên dụng:** Cổ cao, chống thấm, đế bám tốt. (Quan trọng nhất)
* **Áo khoác 3 lớp:** Lớp trong giữ nhiệt (len/nỉ), lớp giữa cách nhiệt (áo phao lông vũ), lớp ngoài chống gió/chống nước.
* **Quần trekking:** Thoải mái, co giãn, nhanh khô.
* **Tất (vớ):** Dày, chuyên dụng cho trekking (mang 2-3 đôi).

### Vật dụng "Sinh tồn"
* **Gậy trekking:** Tối thiểu 1 gậy, tốt nhất là 2 gậy.
* **Balo trekking:** Có trợ lực hông (từ 40L trở lên).
* **Bình nước cá nhân:** Tối thiểu 1.5 lít.
* **Đèn pin đội đầu:** Và pin dự phòng.
* **Túi ngủ (nếu cắm trại):** Đảm bảo phù hợp với nhiệt độ (loại -5 độ C).

### Đồ dùng y tế & khác
* **Thuốc cá nhân:** Băng gâu, thuốc đau bụng, thuốc chống côn trùng, kem chống nắng.
* **Thanh năng lượng / Sô cô la / Viên sủi C:** Cứu cánh khi bạn tụt sức.
* **Sạc dự phòng:** Đảm bảo đầy pin.
* **Giấy tờ tùy thân:** Bọc trong túi chống nước.

![Núi non](https://picsum.photos/id/29/800/400)

Sự chuẩn bị tốt nhất chính là sự tôn trọng bạn dành cho ngọn núi, và cho chính sự an toàn của bản thân.

$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/29/600/400',
    authorName: 'Quỳnh Đặng',
    createdAt: DateTime(2025, 10, 2),
    tags: ['trekking', 'mẹo du lịch', 'tà xùa'],
  ),
  // Bài 8
  BlogArticle(
    id: 'bai-viet-8',
    title: 'Câu chuyện làng lụa Vạn Phúc: Nơi thời gian dệt nên hoa gấm',
    excerpt: 'Hơn 1000 năm tuổi, làng lụa Vạn Phúc (Hà Đông) vẫn giữ được nét đẹp truyền thống bên cạnh sự náo nhiệt của đô thị. Cùng nghe nghệ nhân kể chuyện nghề.',
    content: """
# Lụa Vạn Phúc: Nghìn năm một nét nghề

Nằm cách trung tâm Hà Nội không xa, Vạn Phúc như một ốc đảo của thời gian. Tiếng lách cách của khung dệt vẫn đều đặn vang lên, một âm thanh của quá khứ xen lẫn hiện tại. Chúng tôi tìm đến đây không phải chỉ để mua lụa, mà để nghe chuyện.

Lụa Vạn Phúc nổi tiếng với sự mềm mại, hoa văn tinh xảo và độ bền. Nhưng để có được một tấm lụa, người thợ phải trải qua hàng chục công đoạn, từ nuôi tằm, ươm tơ, xe sợi, đến dệt và nhuộm. Mỗi công đoạn đều đòi hỏi sự kiên nhẫn và tỉ mỉ tuyệt đối.

![Lụa](https://picsum.photos/id/305/800/400)

Nghệ nhân Nguyễn Thị Lan, người có 60 năm trong nghề, chia sẻ: "Nghề này vất vả, nhưng bỏ không được. Nó là cái nghiệp, là niềm tự hào của cả làng. Giờ máy móc nhiều, nhưng lụa dệt tay vẫn có cái 'hồn' riêng mà máy không thay thế được."

Đi dạo trong làng lụa, bạn không chỉ mua được một món quà, mà còn chạm vào một di sản văn hóa đang được gìn giữ mỗi ngày.

$_loremIpsumParagraph
$_loremIpsumParagraph
""",
    featuredImageUrl: 'https://picsum.photos/id/305/600/400',
    authorName: 'GoLoca Editor',
    createdAt: DateTime(2025, 9, 25),
    tags: ['làng nghề', 'vạn phúc', 'hà nội'],
  ),
];