class AuthorsController < ApplicationController
  allow_unauthenticated_access only: [ :show ]

  def show
    @author = Author.includes(published_resources: [ :phases, :audience_types ]).find(params[:id])
    @resource_sort = %w[ name_asc name_desc updated_at_desc updated_at_asc ].include?(params[:resource_sort]) ? params[:resource_sort] : "name_asc"
    direction = @resource_sort.end_with?("_asc") ? :asc : :desc
    column = @resource_sort.start_with?("updated_at") ? :updated_at : :name
    @published_resources = @author.published_resources.order(column => direction, id: direction)
  end
end
