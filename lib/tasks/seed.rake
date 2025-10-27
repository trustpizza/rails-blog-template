namespace :db do
  namespace :seed do
    desc "Seed roles"
    task roles: :environment do
      load Rails.root.join('db', 'seeds', 'roles.rb')
    end

    desc "Seed users"
    task users: :environment do
      load Rails.root.join('db', 'seeds', 'users.rb')
    end

    desc "Seed categories"
    task categories: :environment do
      load Rails.root.join('db', 'seeds', 'categories.rb')
    end

    desc "Seed tags"
    task tags: :environment do
      load Rails.root.join('db', 'seeds', 'tags.rb')
    end

    desc "Seed blog posts"
    task posts: :environment do
      load Rails.root.join('db', 'seeds', 'posts.rb')
    end

    desc "Seed mapping data"
    task mapping: :environment do
      load Rails.root.join('db', 'seeds', 'mapping.rb')
    end

    desc "Seed blog data (roles, users, categories, tags, posts)"
    task blog: :environment do
      Rake::Task['db:seed:roles'].invoke
      Rake::Task['db:seed:users'].invoke
      Rake::Task['db:seed:categories'].invoke
      Rake::Task['db:seed:tags'].invoke
      Rake::Task['db:seed:posts'].invoke
    end

    desc "Seed all data"
    task all: :environment do
      Rake::Task['db:seed:blog'].invoke
      Rake::Task['db:seed:mapping'].invoke
    end
  end
end