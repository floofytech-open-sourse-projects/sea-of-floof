require "io/console"

class PirateGame
  ROLES = ["Navigator","Cook","Gunner","Deckhand","Carpenter","Lookout","Quartermaster","Surgeon","Powder Monkey"]
  NAMES = ["Barnacle Bill","One-Eyed Wanda","Salty Sam","Red Marrow","Pegleg Pete","Stormy Jane","Ironhook Ivan","Misty Morgan","Sharkbait Lou","Cinder Quinn","Tanglebeard","Razor Ruth"]
  MERCHANT_NAMES = ["Trader Tilda","Coin-Eye Carlo","Silent Soria","Bright-Eyed Bex"]
  ENEMY_TYPES = [
    { name:"Rival Pirate",hp:20,dmg:5,coins:(5..15),loot:["Rum Bottle","Rusty Cutlass"] },
    { name:"Island Raider",hp:25,dmg:6,coins:(10..20),loot:["Bone Charm","Jagged Dagger"] },
    { name:"Cursed Marine",hp:30,dmg:7,coins:(15..25),loot:["Black Pearl","Kelp Talisman"] }
  ]
  MERCHANT_STOCK = [
    { name:"Ship Planks",type: :repair,price:10 },
    { name:"Dried Rations",type: :junk,price:5 },
    { name:"Spyglass",type: :buff,price:15 },
    { name:"Charm of Luck",type: :buff,price:20 }
  ]
  MAX_INVENTORY = 7

  attr_accessor :gold,:ship_health,:islands,:crew,:inventory

  def initialize
    @gold = 10
    @ship_health = 100
    @islands = ["Skull Reef","Parrot Cay","Stormbreaker Atoll","Lost Coconut Isle","Whispering Lagoon","Fogbreaker Key"]
    @crew = generate_crew
    @inventory = []
  end

  def clear_screen
    print "\e[H\e[2J"
  end

  def generate_crew
    size = rand(3..21)
    crew = []
    size.times do
      crew << { name:NAMES.sample, role:ROLES.sample }
    end
    crew
  end

  def start
    puts "🏴‍☠️ Ahoy, Captain! Welcome to the Pirate Islands!"
    puts "Crew size: #{@crew.size}"
    @crew.each { |m| puts " - #{m[:name]} the #{m[:role]}" }
    puts "\nCommands: sail, stats, crew, inv, quit."

    loop do
      print "\n> "
      input = gets&.strip&.downcase
      break if input.nil?
      case input
      when "sail" then sail_to_island
      when "stats" then show_stats
      when "crew" then show_crew
      when "inv"  then show_inventory
      when "quit" then break
      else puts "Unknown command."
      end
    end
  end

  def sail_to_island
    puts "\n⛵ Sailing..."
    island = @islands.sample
    puts "\n🌴 You arrive at #{island}!"
    roll = rand
    if roll < 0.33
      enemy = ENEMY_TYPES.sample.dup
      enemy[:current_hp] = enemy[:hp]
      puts "⚔️ An enemy is here..."
      sleep 1
      cdda_combat(enemy)
    elsif roll < 0.66
      merchant_event
    else
      classic_event
    end
  end

  def classic_event
    case rand(1..3)
    when 1 then find_treasure
    when 2 then storm_damage
    when 3 then quiet_shore
    end
  end

  def find_treasure
    loot = rand(5..20)
    @gold += loot
    puts "💰 Found #{loot} coins!"
    item = ["Old Map","Strange Idol","Glittering Shell"].sample
    if add_item_to_inventory(item)
      puts "Found #{item}."
    else
      puts "Found #{item}, but inventory full."
    end
  end

  def quiet_shore
    puts "🌊 Quiet shore. Nothing happens."
  end

  def storm_damage
    dmg = rand(5..25)
    puts "⛈️ Storm hits! Ship takes #{dmg} damage!"
    @ship_health -= dmg
    check_ship
  end

  def merchant_event
    name = MERCHANT_NAMES.sample
    puts "🧉 Merchant #{name} appears."
    loop do
      puts "\nMerchant: talk, buy, sell, leave"
      print "merchant> "
      input = gets&.strip&.downcase
      break if input.nil?
      case input
      when "talk" then puts "#{name}: \"Everything has a price.\""
      when "buy"  then merchant_buy
      when "sell" then merchant_sell
      when "leave" then break
      else puts "?"
      end
    end
  end

  def merchant_buy
    MERCHANT_STOCK.each_with_index { |i,idx| puts "#{idx+1}. #{i[:name]} (#{i[:price]})" }
    print "buy> "
    choice = gets&.strip
    return if choice.nil? || choice=="back"
    idx = choice.to_i - 1
    return unless idx.between?(0,MERCHANT_STOCK.size-1)
    item = MERCHANT_STOCK[idx]
    return puts "Not enough coins." if @gold < item[:price]
    return puts "Inventory full." unless inventory_space_available?
    @gold -= item[:price]
    add_item_to_inventory(item[:name])
    puts "Bought #{item[:name]}."
  end

  def merchant_sell
    return puts "Nothing to sell." if @inventory.empty?
    @inventory.each_with_index { |i,idx| puts "#{idx+1}. #{i}" }
    print "sell> "
    choice = gets&.strip
    return if choice.nil? || choice=="back"
    idx = choice.to_i - 1
    return unless idx.between?(0,@inventory.size-1)
    item = @inventory.delete_at(idx)
    @gold += 5
    puts "Sold #{item}."
  end

  def inventory_space_available?
    @inventory.size < MAX_INVENTORY
  end

  def add_item_to_inventory(item)
    return false unless inventory_space_available?
    @inventory << item
    true
  end

  def show_inventory
    puts "\nInventory #{@inventory.size}/#{MAX_INVENTORY}:"
    @inventory.empty? ? puts("Empty.") : @inventory.each_with_index { |i,idx| puts "#{idx+1}. #{i}" }
  end

  def cdda_combat(enemy)
    size = 5
    player = [2,2]
    enemy_pos = [rand(0...size),rand(0...size)]

    loop do
      clear_screen
      puts "⚔️ Fighting #{enemy[:name]}"
      draw_grid(size,player,enemy_pos)
      puts "#{enemy[:name]} HP: #{enemy[:current_hp]}"
      puts "Ship HP: #{@ship_health}"
      puts "w/a/s/d move, f attack, r run"
      key = STDIN.getch.downcase

      case key
      when "w" then player[1]-=1 if player[1]>0
      when "s" then player[1]+=1 if player[1]<size-1
      when "a" then player[0]-=1 if player[0]>0
      when "d" then player[0]+=1 if player[0]<size-1
      when "f"
        if adjacent?(player,enemy_pos)
          dmg = rand(6..10)
          enemy[:current_hp] -= dmg
          puts "\nHit for #{dmg}!"
          sleep 0.5
          if enemy[:current_hp] <= 0
            win_combat(enemy)
            return
          end
        else
          puts "\nToo far."
          sleep 0.5
        end
      when "r"
        puts "\nRetreat!"
        sleep 0.5
        return
      end

      if enemy[:current_hp] > 0
        enemy_turn(size,enemy,enemy_pos,player)
      end

      if @ship_health <= 0
        clear_screen
        puts "💀 Ship destroyed."
        exit
      end
    end
  end

  def draw_grid(size,p,e)
    puts
    size.times do |y|
      row=""
      size.times do |x|
        row << (p==[x,y] ? "P " : e==[x,y] ? "E " : ". ")
      end
      puts row
    end
  end

  def adjacent?(a,b)
    (a[0]-b[0]).abs + (a[1]-b[1]).abs == 1
  end

  def enemy_turn(size,enemy,enemy_pos,player)
    if adjacent?(enemy_pos,player)
      dmg = enemy[:dmg]
      puts "\n#{enemy[:name]} hits for #{dmg}!"
      @ship_health -= dmg
      sleep 0.5
      return
    end
    dx = player[0] <=> enemy_pos[0]
    dy = player[1] <=> enemy_pos[1]
    nx = enemy_pos[0] + dx
    ny = enemy_pos[1] + dy
    if nx.between?(0,size-1) && ny.between?(0,size-1)
      enemy_pos[0]=nx
      enemy_pos[1]=ny
    end
  end

  def win_combat(enemy)
    clear_screen
    puts "Victory!"
    coins = rand(enemy[:coins])
    @gold += coins
    puts "Looted #{coins} coins."
    item = enemy[:loot].sample
    if add_item_to_inventory(item)
      puts "Got #{item}."
    else
      puts "Inventory full, dropped #{item}."
    end
  end

  def check_ship
    if @ship_health <= 0
      puts "Ship destroyed."
      exit
    end
  end

  def show_stats
    puts "\nCoins: #{@gold}"
    puts "Ship HP: #{@ship_health}"
    puts "Crew: #{@crew.size}"
    puts "Inventory: #{@inventory.size}/#{MAX_INVENTORY}"
  end

  def show_crew
    puts "\nCrew:"
    @crew.each { |m| puts " - #{m[:name]} the #{m[:role]}" }
  end
end

PirateGame.new.start

