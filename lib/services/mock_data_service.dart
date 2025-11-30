import '../models/menu_model.dart';

class MockDataService {
  static MenuResult getMenu() {
    return MenuResult(
      restaurantName: "Le Gourmand",
      sections: [
        MenuSection(
          title: "主菜 (Mains)",
          items: [
            Dish(
              name: '勃艮第红酒炖牛肉',
              originalName: 'Boeuf Bourguignon',
              description: '一道经典的法国料理，牛肉在红酒中慢炖数小时，肉质酥烂，酱汁浓郁，通常搭配小洋葱和蘑菇。',
              ingredients: ['牛肉', '红酒 (勃艮第)', '珍珠洋葱', '蘑菇', '培根', '百里香'],
              allergens: ['亚硫酸盐 (红酒)'],
              history: '起源于法国勃艮第地区的农家菜，最初是为了让 tough 的牛肉部位变得软嫩。随着时间的推移，它从一道简朴的菜肴演变成了一道享誉全球的高级法式料理，Julia Child 在她的食谱中推广了它。',
              searchKeywords: ['Boeuf Bourguignon', 'Beef Burgundy', 'French Beef Stew', 'Julia Child Beef Bourguignon', 'Traditional French Stew'],
              imageUrls: [
                'https://images.unsplash.com/photo-1534939561126-855b8675edd7?q=80&w=600&auto=format&fit=crop',
                'https://images.unsplash.com/photo-1608039829572-78524f79c4c7?q=80&w=600&auto=format&fit=crop',
                'https://images.unsplash.com/photo-1551024506-0bccd828d307?q=80&w=600&auto=format&fit=crop',
              ],
              price: 24.00,
              currency: '€',
            ),
            Dish(
              name: '法式焗蜗牛 (6只)',
              originalName: 'Escargots de Bourgogne',
              description: '法国名菜，使用勃艮第大蜗牛，配以蒜香黄油和香草烤制而成，口感嫩滑，香气扑鼻。',
              ingredients: ['蜗牛', '黄油', '大蒜', '欧芹'],
              allergens: ['乳制品', '软体动物'],
              history: '食用蜗牛的历史可以追溯到罗马时期。但这道具体的菜肴是在1814年为沙皇亚历山大一世准备宴席时，由Talleyrand的厨师改良而名声大噪。',
              searchKeywords: ['Escargots de Bourgogne', 'French Snails', 'Escargots Garlic Butter', 'Burgundy Snails', 'French Appetizer Snails'],
              imageUrls: [
                 'https://images.unsplash.com/photo-1627308595229-7830a5c91f9f?q=80&w=600&auto=format&fit=crop',
                 'https://images.unsplash.com/photo-1559561853-08451507cbe7?q=80&w=600&auto=format&fit=crop',
              ],
              price: 12.50,
              currency: '€',
            ),
            Dish(
              name: '普罗旺斯炖菜',
              originalName: 'Ratatouille',
              description: '来自普罗旺斯的经典素食炖菜，色彩鲜艳，包含多种夏季蔬菜。',
              ingredients: ['茄子', '西葫芦', '彩椒', '番茄', '洋葱', '大蒜', '橄榄油'],
              allergens: [],
              history: '这道菜最初是尼斯的穷人菜，他们将剩菜剩饭炖在一起。后来它变得非常流行，并在同名动画电影《料理鼠王》中被赋予了传奇色彩。',
              searchKeywords: ['Ratatouille', 'French Vegetable Stew', 'Provence Ratatouille', 'Traditional Ratatouille', 'Summer Vegetable Stew'],
              imageUrls: [
                'https://images.unsplash.com/photo-1572453800999-e8d2d158efb7?q=80&w=600&auto=format&fit=crop',
                'https://images.unsplash.com/photo-1590759668628-05b0fc34bbc7?q=80&w=600&auto=format&fit=crop',
              ],
              price: 18.00,
              currency: '€',
            ),
          ],
        ),
      ],
    );
  }
}
